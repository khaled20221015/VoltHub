namespace VoltHub.Application.Features.Roles;

using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Roles.Dtos;

public interface IRoleService
{
    Task<PagedResult<RoleDto>> GetPagedAsync(RoleFilter filter, CancellationToken cancellationToken = default);

    Task<RoleDto> GetByIdAsync(int id, CancellationToken cancellationToken = default);

    Task<RoleDto> CreateAsync(CreateRoleRequest request, CancellationToken cancellationToken = default);

    Task<RoleDto> UpdateAsync(int id, UpdateRoleRequest request, CancellationToken cancellationToken = default);

    Task DeleteAsync(int id, CancellationToken cancellationToken = default);

    Task<RoleDto> AssignPermissionsAsync(int id, AssignPermissionsRequest request, CancellationToken cancellationToken = default);
}
