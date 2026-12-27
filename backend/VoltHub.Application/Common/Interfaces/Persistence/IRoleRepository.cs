namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Roles.Dtos;
using VoltHub.Domain.Entities;

public interface IRoleRepository
{
    Task<PagedResult<Role>> GetPagedAsync(RoleFilter filter, CancellationToken cancellationToken = default);

    Task<Role?> GetByIdAsync(int id, bool includePermissions = false, CancellationToken cancellationToken = default);

    Task<Role?> GetByNameAsync(string name, CancellationToken cancellationToken = default);

    Task<bool> NameExistsAsync(string name, int? excludeRoleId = null, CancellationToken cancellationToken = default);

    Task<int> CountUsersAsync(int roleId, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<string>> GetPermissionNamesAsync(int roleId, CancellationToken cancellationToken = default);

    Task ReplacePermissionsAsync(int roleId, IEnumerable<int> permissionIds, CancellationToken cancellationToken = default);

    Task AddAsync(Role role, CancellationToken cancellationToken = default);

    void Update(Role role);
}
