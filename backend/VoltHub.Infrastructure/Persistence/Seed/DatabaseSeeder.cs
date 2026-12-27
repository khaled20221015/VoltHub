namespace VoltHub.Infrastructure.Persistence.Seed;

using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;

public class DatabaseSeeder
{
    private const string BoardStationName = "Arduino Demo";

    private static readonly string[] BoardLedNames = { "Bay 1", "Bay 2", "Bay 3" };

    private readonly VoltHubDbContext _context;
    private readonly IPasswordHasher _passwordHasher;
    private readonly SeedSettings _settings;
    private readonly ILogger<DatabaseSeeder> _logger;

    public DatabaseSeeder(
        VoltHubDbContext context,
        IPasswordHasher passwordHasher,
        IOptions<SeedSettings> settings,
        ILogger<DatabaseSeeder> logger)
    {
        _context        = context;
        _passwordHasher = passwordHasher;
        _settings       = settings.Value;
        _logger         = logger;
    }

    public async Task RunAsync(CancellationToken cancellationToken = default)
    {
        await _context.Database.MigrateAsync(cancellationToken);

        await SyncPermissionsAsync(cancellationToken);
        await RetireRemovedPermissionsAsync(cancellationToken);
        await RenameLegacyRolesAsync(cancellationToken);
        await SyncRolesAsync(cancellationToken);
        await EnsureAdministratorAsync(cancellationToken);
        await LinkBoardLedsAsync(cancellationToken);
    }

    private async Task LinkBoardLedsAsync(CancellationToken cancellationToken)
    {
        if (await _context.Leds.AnyAsync(cancellationToken))
        {
            return;
        }

        var stationId = await _context.ChargingStations
            .Where(station => station.Name == BoardStationName)
            .OrderBy(station => station.Id)
            .Select(station => (int?)station.Id)
            .FirstOrDefaultAsync(cancellationToken);

        if (stationId is null)
        {
            _logger.LogInformation(
                "No station called {Station} yet, so the board's LEDs are not linked to any bay.", BoardStationName);

            return;
        }

        var bays = await _context.ChargingBays
            .Where(bay => bay.ChargerId == stationId)
            .OrderBy(bay => bay.Id)
            .Take(BoardLedNames.Length)
            .ToListAsync(cancellationToken);

        for (var i = 0; i < bays.Count; i++)
        {
            _context.Leds.Add(new Led { Name = BoardLedNames[i], ChargingBayId = bays[i].Id });

            _logger.LogInformation(
                "Linked the {Led} LED to {Bay} at {Station}.", BoardLedNames[i], bays[i].Label, BoardStationName);
        }

        await _context.SaveChangesAsync(cancellationToken);
    }

    private async Task SyncPermissionsAsync(CancellationToken cancellationToken)
    {
        var existing = await _context.Permissions
            .Select(permission => permission.Name)
            .ToListAsync(cancellationToken);

        var missing = Permissions.All.Except(existing, StringComparer.OrdinalIgnoreCase).ToList();

        if (missing.Count == 0)
        {
            return;
        }

        foreach (var name in missing)
        {
            _context.Permissions.Add(new Permission
            {
                Name        = name,
                Group       = Permissions.GroupOf(name),
                Description = Describe(name)
            });
        }

        await _context.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("Seeded {Count} new permission(s).", missing.Count);
    }

    private async Task RetireRemovedPermissionsAsync(CancellationToken cancellationToken)
    {
        var known = Permissions.All.ToList();

        var gone = await _context.Permissions
            .Where(permission => !known.Contains(permission.Name))
            .ToListAsync(cancellationToken);

        if (gone.Count == 0)
        {
            return;
        }

        var goneIds = gone.Select(permission => permission.Id).ToList();

        var grants = await _context.RolePermissions
            .Where(rolePermission => goneIds.Contains(rolePermission.PermissionId))
            .ToListAsync(cancellationToken);

        _context.RolePermissions.RemoveRange(grants);
        _context.Permissions.RemoveRange(gone);

        await _context.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "Retired {Count} permission(s) no longer in the code: {Names}.",
            gone.Count, string.Join(", ", gone.Select(permission => permission.Name)));
    }

    private async Task RenameLegacyRolesAsync(CancellationToken cancellationToken)
    {
        var renamed = 0;

        foreach (var (oldNormalizedName, newName) in RoleNames.RenamedFrom)
        {
            var role = await _context.Roles
                .FirstOrDefaultAsync(candidate => candidate.NormalizedName == oldNormalizedName, cancellationToken);

            if (role is null)
            {
                continue;
            }

            var newNormalizedName = newName.ToUpperInvariant();

            var taken = await _context.Roles
                .AnyAsync(candidate => candidate.NormalizedName == newNormalizedName, cancellationToken);

            if (taken)
            {
                _logger.LogWarning(
                    "Cannot rename role {OldName} because {NewName} already exists. Merge them by hand.",
                    role.Name, newName);

                continue;
            }

            role.Name           = newName;
            role.NormalizedName = newNormalizedName;
            renamed++;
        }

        if (renamed > 0)
        {
            await _context.SaveChangesAsync(cancellationToken);

            _logger.LogInformation("Renamed {Count} role(s) to the current names.", renamed);
        }
    }

    private async Task SyncRolesAsync(CancellationToken cancellationToken)
    {
        var permissionsByName = await _context.Permissions
            .ToDictionaryAsync(permission => permission.Name, permission => permission, cancellationToken);

        var wanted = new Dictionary<string, (string Description, IReadOnlyList<string> Permissions)>
        {
            [RoleNames.Admin] = (
                "Full access to VoltHub.",
                Permissions.All),

            [RoleNames.StationOwner] = (
                "Runs a charging station.",
                new[]
                {
                    Permissions.Chargers.View,
                    Permissions.Chargers.Create,
                    Permissions.Wallet.View,
                    Permissions.Wallet.TopUp
                }),

            [RoleNames.EvDriver] = (
                "Drives an EV and uses the chargers.",
                new[]
                {
                    Permissions.Chargers.View,
                    Permissions.Bookings.View,
                    Permissions.Bookings.Create,
                    Permissions.Bookings.Cancel,
                    Permissions.Wallet.View,
                    Permissions.Wallet.TopUp
                })
        };

        foreach (var (roleName, definition) in wanted)
        {
            var normalized = roleName.ToUpperInvariant();

            var role = await _context.Roles
                .Include(candidate => candidate.RolePermissions)
                .FirstOrDefaultAsync(candidate => candidate.NormalizedName == normalized, cancellationToken);

            if (role is null)
            {
                role = new Role
                {
                    Name           = roleName,
                    NormalizedName = normalized,
                    Description    = definition.Description,
                    IsSystemRole   = true,
                    CreatedAt      = DateTime.UtcNow
                };

                _context.Roles.Add(role);
                await _context.SaveChangesAsync(cancellationToken);

                _logger.LogInformation("Seeded role {RoleName}.", roleName);
            }

            var wantedIds = definition.Permissions
                .Where(permissionsByName.ContainsKey)
                .Select(name => permissionsByName[name].Id)
                .ToHashSet();

            var heldIds = role.RolePermissions.Select(rolePermission => rolePermission.PermissionId).ToHashSet();

            var toGrant  = wantedIds.Except(heldIds).ToList();
            var toRevoke = role.RolePermissions.Where(held => !wantedIds.Contains(held.PermissionId)).ToList();

            foreach (var permissionId in toGrant)
            {
                _context.RolePermissions.Add(new RolePermission { RoleId = role.Id, PermissionId = permissionId });
            }

            _context.RolePermissions.RemoveRange(toRevoke);

            if (toGrant.Count > 0 || toRevoke.Count > 0)
            {
                await _context.SaveChangesAsync(cancellationToken);

                _logger.LogInformation(
                    "Role {RoleName}: granted {Granted} permission(s), took back {Revoked}.",
                    roleName, toGrant.Count, toRevoke.Count);
            }
        }
    }

    private async Task EnsureAdministratorAsync(CancellationToken cancellationToken)
    {
        if (await _context.Users.AnyAsync(cancellationToken))
        {
            return;
        }

        if (string.IsNullOrWhiteSpace(_settings.AdminPassword))
        {
            _logger.LogWarning(
                "No Seed:AdminPassword is configured, so no administrator was created. " +
                "Set it in appsettings.Development.json or in user secrets and restart.");

            return;
        }

        var administrator = await _context.Roles
            .FirstOrDefaultAsync(role => role.NormalizedName == RoleNames.Admin.ToUpperInvariant(), cancellationToken);

        var user = new User
        {
            UserName           = _settings.AdminUserName,
            NormalizedUserName = _settings.AdminUserName.ToUpperInvariant(),
            Email              = _settings.AdminEmail,
            NormalizedEmail    = _settings.AdminEmail.ToUpperInvariant(),
            FullName           = _settings.AdminFullName,
            PasswordHash       = _passwordHasher.Hash(_settings.AdminPassword),
            CreatedAt          = DateTime.UtcNow
        };

        if (administrator is not null)
        {
            user.UserRoles.Add(new UserRole { Role = administrator, AssignedAt = DateTime.UtcNow });
        }

        _context.Users.Add(user);
        await _context.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("Seeded the first administrator: {UserName}.", user.UserName);
    }

    private static string Describe(string permission)
    {
        var parts = permission.Split('.');

        return parts.Length == 2
            ? $"{parts[1]} {parts[0].ToLowerInvariant()}"
            : permission;
    }
}
