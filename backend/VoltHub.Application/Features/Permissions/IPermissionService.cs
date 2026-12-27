namespace VoltHub.Application.Features.Permissions;

using VoltHub.Application.Features.Permissions.Dtos;

public interface IPermissionService
{
    Task<IReadOnlyList<PermissionDto>> GetAllAsync(CancellationToken cancellationToken = default);

    Task<IReadOnlyList<PermissionGroupDto>> GetGroupedAsync(CancellationToken cancellationToken = default);
}
