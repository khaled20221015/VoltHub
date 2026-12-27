# VoltHub API

Clean architecture back end for the VoltHub final project: SQL Server for users, roles and
permissions, JWT bearer tokens for the Flutter app, and the existing ESP32 LED endpoints
moved behind the same authorization.

## The four layers

Each layer is its own project, and each one may only reference the layer below it.

```
VoltHubAPI              Presentation     controllers, Program.cs, Swagger, middleware
      |
VoltHub.Infrastructure  Infrastructure   EF Core, SQL Server, JWT signing, ESP32 HTTP client
      |
VoltHub.Application     Application      use cases, DTOs, filters, interfaces
      |
VoltHub.Domain          Domain           entities, enums, permission catalogue
```

`VoltHub.Domain` references nothing. `VoltHub.Application` knows only the domain and its own
interfaces, so it contains no EF Core and no HTTP. Everything that touches the outside world
sits behind an interface that `VoltHub.Infrastructure` implements, which is why the API
project only has to call `AddApplication()` and `AddInfrastructure(configuration)`.

## Project map

| Project | What lives there |
| --- | --- |
| `VoltHub.Domain` | `Entities/` (User, Role, Permission, UserRole, RolePermission, RefreshToken, Led, ...), `Constants/Permissions.cs` |
| `VoltHub.Application` | `Common/Interfaces/` (repositories, token service, password hasher, device client), `Common/Models/` (ApiResponse, PagedRequest, PagedResult), `Features/{Auth,Users,Roles,Permissions,Device}/` |
| `VoltHub.Infrastructure` | `Persistence/` (DbContext, configurations, repositories, migrations, seeder), `Identity/` (JWT + PBKDF2), `Devices/Esp32DeviceClient.cs` |
| `VoltHubAPI` | `Controllers/`, `Authorization/` (permission policies), `Middleware/`, `Swagger/`, `Program.cs` |

## Database

Database name: **VoltHub**. It is created and migrated automatically the first time you run
the API, then seeded with the permission catalogue, three roles and the first administrator.

| Table | Purpose |
| --- | --- |
| `Users` | Login accounts. Passwords are PBKDF2 hashes, never plain text. |
| `Roles` | Admin, Station Owner and EV Driver are seeded and marked `IsSystemRole`. |
| `Permissions` | The catalogue, kept in step with `Domain/Constants/Permissions.cs` in both directions: a new constant is inserted, and one removed from the code is deleted along with every grant of it. |
| `UserRoles` | Which roles a user holds. |
| `RolePermissions` | Which permissions a role grants. |
| `RefreshTokens` | Long lived tokens, so the app does not ask for the password again. |
| `PasswordResetCodes` | The 6 digit codes emailed for a forgotten password. Only the hash is kept. |
| `Chargers` | Stations and home chargers in one table, told apart by `Type`. |
| `ChargingBays` | The plugs at a place, each with its own speed and price. |
| `Bookings` | A driver holding one bay for a stretch of time, with the meter of how long it really charged. |
| `Wallets` / `Payments` | Every dinar in the system and every move it made. There is no cash. |
| `Leds` | The LEDs on the ESP32 board, one row each (`Bay 1`, `Bay 2`, `Bay 3`), named after the charging bay it stands for and pointing at it. |

`Users` and `Roles` are soft deleted: `IsDeleted` is set and a global query filter hides the
row from every query, so audit trails still resolve.

## Running it

1. Check the connection string in `VoltHubAPI/appsettings.json` points at your SQL Server.
2. Copy `VoltHubAPI/appsettings.Development.example.json` to `appsettings.Development.json`
   (git ignores the copy) and set `Jwt:Key` and `Seed:AdminPassword`. The password is used
   only while the `Users` table is empty.
3. Run the `VoltHubAPI` project. Swagger opens at `/swagger`.

```bash
dotnet run --project VoltHubAPI
```

Seeded administrator: user name `admin`, password whatever `Seed:AdminPassword` says.

## Getting a token

`POST /api/auth/login` is the token endpoint, and the only one besides `/api/auth/refresh`
that works without a token.

```json
POST /api/auth/login
{ "userNameOrEmail": "admin", "password": "<Seed:AdminPassword>" }
```

```json
{
  "success": true,
  "message": "Signed in successfully.",
  "data": {
    "accessToken": "eyJhbGciOi...",
    "tokenType": "Bearer",
    "expiresAtUtc": "2026-09-03T22:51:35Z",
    "refreshToken": "0m2P...",
    "refreshTokenExpiresAtUtc": "2026-09-10T21:51:35Z",
    "user": {
      "id": 1,
      "userName": "admin",
      "phoneNumber": null,
      "createdAtUtc": "2026-09-03T21:51:23Z",
      "roles": ["Admin"],
      "permissions": ["Users.View", "..."]
    }
  }
}
```

In Swagger: copy `accessToken`, press **Authorize** at the top of the page, paste it. Every
other endpoint then sends `Authorization: Bearer ...` for you.

Access tokens last 60 minutes. When one expires, call `POST /api/auth/refresh` with the
refresh token; a new pair comes back and the old refresh token stops working. If a revoked
refresh token is ever presented again, every session for that user is dropped, because the
usual reason that happens is a stolen token.

## Authorization

Every endpoint requires a token. That is enforced once, in `Program.cs`, with a fallback
policy, so a new controller is protected by default and has to opt out with
`[AllowAnonymous]` rather than opting in.

On top of that, each action names the permission it needs:

```csharp
[HasPermission(Permissions.Users.Create)]
[HttpPost]
public async Task<...> Create(CreateUserRequest request, CancellationToken cancellationToken)
```

Permissions travel inside the token as claims, so checking one costs no database round trip.
`PermissionPolicyProvider` builds the matching policy on demand, which means adding a
permission never means registering a policy by hand.

**To add a permission:** add a `const string` to `Domain/Constants/Permissions.cs`, put
`[HasPermission(...)]` on the action, and restart. The seeder inserts it and grants it to
Admin automatically. Removing the constant deletes the row and every grant of it, so the
catalogue never drifts away from the code.

### Seeded roles

Every role is granted exactly what its own screens call, and nothing more. The lists live in
`DatabaseSeeder.SyncRolesAsync`, and the seeder revokes as well as grants: narrowing a list
there narrows the role on the next start.

| Role | Permissions |
| --- | --- |
| Admin | everything, including permissions added later |
| Station Owner | `Chargers.View`, `Chargers.Create`, `Wallet.View`, `Wallet.TopUp` |
| EV Driver | `Chargers.View`, `Bookings.View`, `Bookings.Create`, `Bookings.Cancel`, `Wallet.View`, `Wallet.TopUp` |

`Chargers.Approve` is deliberately Admin only: a Station Owner able to wave their own
submission through would make the review step decoration.

## Endpoints

| Method | Route | Permission |
| --- | --- | --- |
| POST | `/api/auth/login` | anonymous |
| POST | `/api/auth/refresh` | anonymous |
| POST | `/api/auth/forgot-password` | anonymous |
| POST | `/api/auth/verify-reset-code` | anonymous |
| POST | `/api/auth/reset-password` | anonymous |
| POST | `/api/auth/logout` | any signed in user |
| POST | `/api/auth/logout-all` | any signed in user |
| GET | `/api/auth/me` | any signed in user |
| POST | `/api/auth/change-password` | any signed in user |
| GET | `/api/users` | `Users.View` |
| GET | `/api/users/{id}` | `Users.View` |
| POST | `/api/users` | `Users.Create` |
| PUT | `/api/users/{id}` | `Users.Update` |
| DELETE | `/api/users/{id}` | `Users.Delete` |
| PUT | `/api/users/{id}/roles` | `Users.ManageRoles` |
| PATCH | `/api/users/{id}/status` | `Users.Update` |
| POST | `/api/users/{id}/reset-password` | `Users.Update` |
| GET | `/api/roles` | `Roles.View` |
| GET | `/api/roles/{id}` | `Roles.View` |
| POST | `/api/roles` | `Roles.Create` |
| PUT | `/api/roles/{id}` | `Roles.Update` |
| DELETE | `/api/roles/{id}` | `Roles.Delete` |
| PUT | `/api/roles/{id}/permissions` | `Roles.ManagePermissions` |
| GET | `/api/permissions` | `Permissions.View` |
| GET | `/api/permissions/grouped` | `Permissions.View` |
| GET | `/api/device/leds` | `Device.View` |
| GET | `/api/device/status` | `Device.View` |
| GET | `/api/device/notifications` | `Device.View` |
| GET | `/api/device/leds/{led}/status` | `Device.View` |
| POST | `/api/device/leds` | any signed in user (`Device.Control` is commented out on purpose) |

## The ESP32 board and keypad codes

The board has three LEDs, and each one stands for a bay of the **Arduino Demo** station. They
used to be an enum; now they are rows of the `Leds` table:

| Id | Name | ChargingBayId | Bay |
| --- | --- | --- | --- |
| 1 | Bay 1 | 20 | Bay 1 |
| 2 | Bay 2 | 21 | Bay 2 |
| 3 | Bay 3 | 22 | Bay 3 |

`DatabaseSeeder` fills the table once, while it is empty: the LEDs go to the station's bays in
order. After that the table is the only place that says which LED is which bay, so making an
LED stand for another bay is one `UPDATE Leds SET ChargingBayId = ...`.

**Only an EV Driver can book.** `BookingService.CreateAsync` checks the `role` claims in the
token and refuses an Admin or a Station Owner with `403 Only EV Driver accounts can book a bay.`,
from the app and from Swagger alike, because a booking is what switches a bay on.

**A booking on a bay with an LED gets a 6 digit code** (`Bookings.AccessCode`), random from
the secure generator and never the same as another live booking's at that station. Bookings at
every other station have no code. The driver sees it in the app, and `BookingDto.accessCode`
carries it only while the booking can still use it.

**The code works only during its own booking.** Every 5 seconds `KeypadCodeWorker` asks
`KeypadCodeService` which booking is running on each LED's bay right now, and sends the board
all three codes at once:

```
POST http://<board>/codes
Bay+1=482913&Bay+2=&Bay+3=
```

The `+` is the space of the form encoding, so the board reads the names back as `Bay 1`,
`Bay 2` and `Bay 3`. An empty value means nobody's booking is running on that bay. On the board:

- typing a code on the keypad, then `#`, switches on the LED that has that code;
- when an LED's code changes or empties (the booking ended or was cancelled), that LED goes off;
- `POST /api/device/leds` can always switch an LED off, but on only after the running
  booking's code was typed (the board answers `403 locked` otherwise).

The API sends the board the codes rather than the board asking the API, because the API listens
on `localhost` only and the board is already reached this way for everything else. The codes
travel over the local network in plain HTTP, like the other calls to the board.
`GET http://<board>/codes` shows which LEDs hold a code, never the code itself.

Two things follow from the API being the one that sends:

- A board that restarts forgets its codes and switches everything off; it has them back within
  5 seconds, and the driver types their code again.
- While the API is stopped, the board keeps the last codes it was sent, so an LED that is on stays
  on past its booking's end until the API runs again and clears it.

## Filtering, sorting and paging

`GET /api/users` and `GET /api/roles` take their filter as a query string:

```
/api/users?search=sara&isActive=true&roleId=3&pageNumber=1&pageSize=20&sortBy=userName&sortDirection=asc
```

`search` matches user name, email and full name. `sortBy` accepts `userName`, `email`,
`fullName`, `createdAt` and `lastLoginAt`; anything else falls back to newest first, so a bad
value cannot break the query. `pageSize` is capped at 100.

The reply carries the numbers a list screen needs to draw a pager:

```json
{ "items": [], "totalCount": 42, "pageNumber": 1, "pageSize": 20,
  "totalPages": 3, "hasPrevious": false, "hasNext": true }
```

## Response shape

Success and failure use the same envelope, so the Flutter client has one model to parse:

```json
{ "success": true,  "message": "...", "data": {}, "errors": null }
```

```json
{ "success": false, "message": "One or more validation errors occurred.",
  "data": null, "errors": { "UserName": ["User name 'sara' is already taken."] } }
```

`ExceptionHandlingMiddleware` maps the application layer's exceptions onto status codes:
400 validation, 401 unauthorized, 404 not found, 409 conflict, 500 for anything else.

## Notes for the Flutter side

- Store `accessToken` and `refreshToken` in secure storage.
- Send `Authorization: Bearer <accessToken>` on every request.
- On a 401, call `/api/auth/refresh` once and retry. If that also fails, send the user back
  to the login screen.
- `data.user.permissions` from login or `/api/auth/me` is what the UI should use to decide
  which buttons to draw. The API still checks on every call, so that list is a convenience,
  not the security boundary.
- An access token stays valid until it expires even if the account is deleted or deactivated
  in the meantime. The refresh tokens are revoked immediately, so the session ends within the
  access token lifetime at the latest. Shorten `Jwt:AccessTokenMinutes` if that window
  matters for your demo.

## EF Core migrations

`dotnet-ef` is pinned as a local tool, so its version always matches the project.

```bash
dotnet tool restore
```

```bash
dotnet ef migrations add <Name> --project VoltHub.Infrastructure --startup-project VoltHubAPI --output-dir Persistence/Migrations
```

```bash
dotnet ef database update --project VoltHub.Infrastructure --startup-project VoltHubAPI
```

The API also applies pending migrations on start up, so `database update` is only needed
when you want to migrate without running the app.

## Configuration

| Key | Meaning |
| --- | --- |
| `ConnectionStrings:VoltHubConnection` | SQL Server connection string |
| `Jwt:Key` | Signing key, at least 32 characters. Real deployments should keep it in user secrets or an environment variable, not in `appsettings.json`. |
| `Jwt:AccessTokenMinutes` | Access token lifetime, default 60 |
| `Jwt:RefreshTokenDays` | Refresh token lifetime, default 7 |
| `Seed:AdminPassword` | First administrator's password, used only while `Users` is empty |
| `Esp32:BaseUrl` | `auto` (default): `Esp32BoardFinder` takes this PC's router address, puts `BoardLastNumber` last, and checks the board answers there, the same rule the sketch uses to pick its own address. It searches again whenever the board stops answering. Any full URL instead, e.g. `http://10.113.111.200`, is used as it is. |
| `Esp32:BoardLastNumber` | Last number of the board's address, `200`. Must match `STATIC_LAST_OCTET` in the sketch. |
| `Smtp:Host`, `Smtp:Port`, `Smtp:EnableSsl` | Mail server for forgot password codes, Gmail by default (`smtp.gmail.com`, 587, true) |
| `Smtp:UserName`, `Smtp:Password` | The Gmail address and its App Password. **User Secrets only** (right-click VoltHubAPI > Manage User Secrets). Left empty, the code is written to the API console instead of emailed. |
