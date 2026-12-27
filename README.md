# VoltHub

An EV charging platform: drivers find a station on the map, book a bay, unlock it with a
code on the station's keypad, and pay only for the minutes their car really charged.

Built as a graduation project. It covers the whole path, from the phone to the hardware.

| Part | Folder | Built with |
| --- | --- | --- |
| Mobile app | [`mobile/`](mobile) | Flutter, OpenStreetMap |
| Web API | [`backend/`](backend) | ASP.NET Core 8, EF Core, SQL Server, JWT |
| Charging board | [`firmware/`](firmware) | ESP32 (Arduino), 4x4 keypad, 16x2 LCD |

## Screenshots

| Home and map | Booking and keypad code |
| :---: | :---: |
| ![Driver home and station map](docs/images/home-and-map.png) | ![Confirming a booking and its keypad code](docs/images/booking.png) |

| Station | Live charging | Receipt |
| :---: | :---: | :---: |
| ![Station page](docs/images/station.png) | ![Live charging meter](docs/images/charging.png) | ![Session receipt](docs/images/receipt.png) |

| Station owner dashboard |
| :---: |
| ![Earnings and busy hours](docs/images/owner-dashboard.png) |

## What it does

**EV drivers**
- Find stations and home chargers on a map, with directions in Google Maps
- Book a bay on a 15-minute grid and get a 6-digit keypad code
- Watch energy, cost and time live, and end the session early
- Pay from an in-app wallet, with unused minutes refunded
- See spending over time and rate the station

**Station owners**
- Submit charging places for approval
- See bay status, earnings and the busiest hours
- Rate drivers after a session

**Admins**
- Approve or turn down new places
- See every station and the platform wallet

Top-ups are simulated. No real payment provider is connected.

## How it fits together

```mermaid
flowchart LR
    App["Mobile app<br/>Flutter"] <-->|"HTTP / JSON, JWT"| API["Web API<br/>ASP.NET Core 8"]
    API <-->|EF Core| DB[("SQL Server")]
    API -->|"booking codes, every 5 s"| Board["ESP32 board<br/>keypad, LCD, 3 bays"]
    Board -->|"charging state"| API
    Driver(["Driver at the bay"]) -->|"types 6-digit code"| Board
```

1. The driver books a bay. The price is taken from their wallet.
2. While the booking is running, the API sends its code to the board.
3. The driver types the code on the keypad and the bay switches on.
4. The board reports whether power is flowing, and the API counts only those minutes.
5. At the end, the owner is paid for what was used and the driver gets the rest back.

In the prototype an LED stands in for each bay's power output.

## Getting started

You need the .NET SDK (8 or later), SQL Server, and Flutter with Dart 3.13.2 or later. The board is optional.

### 1. API

```bash
cd backend
cp VoltHubAPI/appsettings.Development.example.json VoltHubAPI/appsettings.Development.json
```

Set `Jwt:Key` (32 characters or more) and `Seed:AdminPassword` in the new file, then:

```bash
dotnet run --project VoltHubAPI --launch-profile http
```

The database is created on the first run, and Swagger opens at <http://localhost:5285/swagger>.
More in [`backend/README.md`](backend/README.md).

### 2. App

```bash
cd mobile
flutter pub get
flutter run
```

On a real phone, join the same Wi-Fi as the computer running the API. The app finds it by itself.
More in [`mobile/README.md`](mobile/README.md).

### 3. Board

Wiring, libraries and upload steps are in [`firmware/README.md`](firmware/README.md).

## Tests

```bash
cd mobile
flutter test
```

## Security notes

This is a prototype meant for a local network. The app, the API and the board talk over plain
HTTP, and the board itself does not authenticate its callers. Put TLS and device authentication
in place before exposing any of it to the internet.
