namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Roles.Dtos;
using VoltHub.Domain.Entities;

public class RoleRepository : IRoleRepository
{
    private readonly VoltHubDbContext _context;

    public RoleRepository(VoltHubDbContext context) => _context = context;

    public async Task<PagedResult<Role>> GetPagedAsync(RoleFilter filter, CancellationToken cancellationToken = default)
    {
        var query = _context.Roles.AsNoTracking().AsQueryable();

        if (!string.IsNullOrWhiteSpace(filter.Search))
        {
            var search = filter.Search.Trim();

            query = query.Where(role =>
                EF.Functions.Like(role.Name, $"%{search}%") ||
                (role.Description != null && EF.Functions.Like(role.Description, $"%{search}%")));
        }

        if (filter.IsSystemRole.HasValue)
        {
            query = query.Where(role => role.IsSystemRole == filter.IsSystemRole.Value);
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await ApplySort(query, filter)
            .Skip(filter.Skip)
            .Take(filter.PageSize)
            .ToListAsync(cancellationToken);

        return new PagedResult<Role>(items, totalCount, filter.PageNumber, filter.PageSize);
    }

    private static IQueryable<Role> ApplySort(IQueryable<Role> query, RoleFilter filter) =>
        (filter.SortBy?.Trim().ToLowerInvariant(), filter.IsDescending) switch
        {
            ("name", true)       => query.OrderByDescending(role => role.Name),
            ("createdat", false) => query.OrderBy(role => role.CreatedAt),
            ("createdat", true)  => query.OrderByDescending(role => role.CreatedAt),
            _                    => query.OrderBy(role => role.Name)
        };

    public async Task<Role?> GetByIdAsync(int id, bool includePermissions = false, CancellationToken cancellationToken = default)
    {
        var query = _context.Roles.AsQueryable();

        if (includePermissions)
        {
            query = query
                .Include(role => role.RolePermissions)
                    .ThenInclude(rolePermission => rolePermission.Permission);
        }

        return await query.FirstOrDefaultAsync(role => role.Id == id, cancellationToken);
    }

    public Task<Role?> GetByNameAsync(string name, CancellationToken cancellationToken = default)
    {
        var normalized = name.Trim().ToUpperInvariant();

        return _context.Roles.FirstOrDefaultAsync(role => role.NormalizedName == normalized, cancellationToken);
    }

    public Task<bool> NameExistsAsync(string name, int? excludeRoleId = null, CancellationToken cancellationToken = default) =>
        _context.Roles.AnyAsync(
            role => role.NormalizedName == name && (excludeRoleId == null || role.Id != excludeRoleId),
            cancellationToken);

    public Task<int> CountUsersAsync(int roleId, CancellationToken cancellationToken = default) =>
        _context.UserRoles.CountAsync(userRole => userRole.RoleId == roleId, cancellationToken);

    public async Task<IReadOnlyList<string>> GetPermissionNamesAsync(int roleId, CancellationToken cancellationToken = default) =>
        await _context.RolePermissions
            .AsNoTracking()
            .Where(rolePermission => rolePermission.RoleId == roleId)
            .Select(rolePermission => rolePermission.Permission.Name)
            .ToListAsync(cancellationToken);

    public async Task ReplacePermissionsAsync(int roleId, IEnumerable<int> permissionIds, CancellationToken cancellationToken = default)
    {
        var wanted   = permissionIds.Distinct().ToList();
        var existing = await _context.RolePermissions
            .Where(rolePermission => rolePermission.RoleId == roleId)
            .ToListAsync(cancellationToken);

        _context.RolePermissions.RemoveRange(
            existing.Where(rolePermission => !wanted.Contains(rolePermission.PermissionId)));

        var alreadyThere = existing.Select(rolePermission => rolePermission.PermissionId).ToHashSet();

        foreach (var permissionId in wanted.Where(permissionId => !alreadyThere.Contains(permissionId)))
        {
            await _context.RolePermissions.AddAsync(
                new RolePermission { RoleId = roleId, PermissionId = permissionId },
                cancellationToken);
        }
    }

    public async Task AddAsync(Role role, CancellationToken cancellationToken = default) =>
        await _context.Roles.AddAsync(role, cancellationToken);

    public void Update(Role role) => _context.Roles.Update(role);

}
