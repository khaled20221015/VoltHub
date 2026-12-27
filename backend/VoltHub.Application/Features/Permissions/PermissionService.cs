namespace VoltHub.Application.Features.Permissions;

using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Permissions.Dtos;

public class PermissionService : IPermissionService
{
    private readonly IUnitOfWork _unitOfWork;

    public PermissionService(IUnitOfWork unitOfWork) => _unitOfWork = unitOfWork;

    public async Task<IReadOnlyList<PermissionDto>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        var permissions = await _unitOfWork.Permissions.GetAllAsync(cancellationToken);

        return permissions.Select(permission => permission.ToDto()).ToList();
    }

    public async Task<IReadOnlyList<PermissionGroupDto>> GetGroupedAsync(CancellationToken cancellationToken = default)
    {
        var permissions = await GetAllAsync(cancellationToken);

        return permissions
            .GroupBy(permission => permission.Group)
            .OrderBy(group => group.Key)
            .Select(group => new PermissionGroupDto
            {
                Group       = group.Key,
                Permissions = group.OrderBy(permission => permission.Name).ToList()
            })
            .ToList();
    }
}
