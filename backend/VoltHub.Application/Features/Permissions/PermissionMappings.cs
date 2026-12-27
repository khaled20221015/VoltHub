namespace VoltHub.Application.Features.Permissions;

using VoltHub.Application.Features.Permissions.Dtos;
using VoltHub.Domain.Entities;

public static class PermissionMappings
{
    public static PermissionDto ToDto(this Permission permission) => new()
    {
        Id          = permission.Id,
        Name        = permission.Name,
        Group       = permission.Group,
        Description = permission.Description
    };
}
