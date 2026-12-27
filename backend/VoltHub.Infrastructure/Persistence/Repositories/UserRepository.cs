namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Users.Dtos;
using VoltHub.Domain.Entities;

public class UserRepository : IUserRepository
{
    private readonly VoltHubDbContext _context;

    public UserRepository(VoltHubDbContext context) => _context = context;

    public async Task<PagedResult<User>> GetPagedAsync(UserFilter filter, CancellationToken cancellationToken = default)
    {
        var query = _context.Users
            .AsNoTracking()
            .Include(user => user.UserRoles)
                .ThenInclude(userRole => userRole.Role)
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(filter.Search))
        {
            var search = filter.Search.Trim();

            query = query.Where(user =>
                EF.Functions.Like(user.UserName, $"%{search}%") ||
                EF.Functions.Like(user.Email, $"%{search}%") ||
                EF.Functions.Like(user.FullName, $"%{search}%"));
        }

        if (filter.RoleId.HasValue)
        {
            query = query.Where(user => user.UserRoles.Any(userRole => userRole.RoleId == filter.RoleId.Value));
        }

        if (filter.CreatedFrom.HasValue)
        {
            query = query.Where(user => user.CreatedAt >= filter.CreatedFrom.Value);
        }

        if (filter.CreatedTo.HasValue)
        {
            query = query.Where(user => user.CreatedAt <= filter.CreatedTo.Value);
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await ApplySort(query, filter)
            .Skip(filter.Skip)
            .Take(filter.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedResult<User>(items, totalCount, filter.PageNumber, filter.PageSize);
    }

    private static IQueryable<User> ApplySort(IQueryable<User> query, UserFilter filter) =>
        (filter.SortBy?.Trim().ToLowerInvariant(), filter.IsDescending) switch
        {
            ("username", false)    => query.OrderBy(user => user.UserName),
            ("username", true)     => query.OrderByDescending(user => user.UserName),
            ("email", false)       => query.OrderBy(user => user.Email),
            ("email", true)        => query.OrderByDescending(user => user.Email),
            ("fullname", false)    => query.OrderBy(user => user.FullName),
            ("fullname", true)     => query.OrderByDescending(user => user.FullName),
            ("createdat", false)   => query.OrderBy(user => user.CreatedAt),
            _                      => query.OrderByDescending(user => user.CreatedAt)
        };

    public async Task<User?> GetByIdAsync(int id, bool includeRoles = false, CancellationToken cancellationToken = default)
    {
        var query = _context.Users.AsQueryable();

        if (includeRoles)
        {
            query = query
                .Include(user => user.UserRoles)
                    .ThenInclude(userRole => userRole.Role);
        }

        return await query.FirstOrDefaultAsync(user => user.Id == id, cancellationToken);
    }

    public async Task<User?> GetByEmailAsync(string email, CancellationToken cancellationToken = default)
    {
        var normalized = email.Trim().ToUpperInvariant();

        return await _context.Users
            .FirstOrDefaultAsync(user => user.NormalizedEmail == normalized, cancellationToken);
    }

    public async Task<User?> GetByUserNameOrEmailAsync(string userNameOrEmail, CancellationToken cancellationToken = default)
    {
        var normalized = userNameOrEmail.Trim().ToUpperInvariant();

        return await _context.Users
            .FirstOrDefaultAsync(
                user => user.NormalizedUserName == normalized || user.NormalizedEmail == normalized,
                cancellationToken);
    }

    public Task<bool> UserNameExistsAsync(string userName, int? excludeUserId = null, CancellationToken cancellationToken = default) =>
        _context.Users.AnyAsync(
            user => user.NormalizedUserName == userName && (excludeUserId == null || user.Id != excludeUserId),
            cancellationToken);

    public Task<bool> EmailExistsAsync(string email, int? excludeUserId = null, CancellationToken cancellationToken = default) =>
        _context.Users.AnyAsync(
            user => user.NormalizedEmail == email && (excludeUserId == null || user.Id != excludeUserId),
            cancellationToken);

    public async Task<int?> GetPlatformAdminIdAsync(CancellationToken cancellationToken = default) =>
        await _context.UserRoles
            .AsNoTracking()
            .Where(userRole => userRole.Role.NormalizedName == "ADMIN")
            .OrderBy(userRole => userRole.UserId)
            .Select(userRole => (int?)userRole.UserId)
            .FirstOrDefaultAsync(cancellationToken);

    public async Task<IReadOnlyList<string>> GetRoleNamesAsync(int userId, CancellationToken cancellationToken = default) =>
        await _context.UserRoles
            .AsNoTracking()
            .Where(userRole => userRole.UserId == userId)
            .Select(userRole => userRole.Role.Name)
            .Distinct()
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<string>> GetPermissionNamesAsync(int userId, CancellationToken cancellationToken = default) =>
        await _context.UserRoles
            .AsNoTracking()
            .Where(userRole => userRole.UserId == userId)
            .SelectMany(userRole => userRole.Role.RolePermissions)
            .Select(rolePermission => rolePermission.Permission.Name)
            .Distinct()
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<int>> GetExistingRoleIdsAsync(IEnumerable<int> roleIds, CancellationToken cancellationToken = default)
    {
        var ids = roleIds.ToList();

        return await _context.Roles
            .AsNoTracking()
            .Where(role => ids.Contains(role.Id))
            .Select(role => role.Id)
            .ToListAsync(cancellationToken);
    }

    public async Task ReplaceRolesAsync(int userId, IEnumerable<int> roleIds, CancellationToken cancellationToken = default)
    {
        var wanted   = roleIds.Distinct().ToList();
        var existing = await _context.UserRoles
            .Where(userRole => userRole.UserId == userId)
            .ToListAsync(cancellationToken);

        _context.UserRoles.RemoveRange(existing.Where(userRole => !wanted.Contains(userRole.RoleId)));

        var alreadyThere = existing.Select(userRole => userRole.RoleId).ToHashSet();

        foreach (var roleId in wanted.Where(roleId => !alreadyThere.Contains(roleId)))
        {
            await _context.UserRoles.AddAsync(
                new UserRole { UserId = userId, RoleId = roleId, AssignedAt = DateTime.UtcNow },
                cancellationToken);
        }
    }

    public async Task AddAsync(User user, CancellationToken cancellationToken = default) =>
        await _context.Users.AddAsync(user, cancellationToken);

    public void Update(User user) => _context.Users.Update(user);

}
