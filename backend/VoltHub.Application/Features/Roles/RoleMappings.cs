namespace VoltHub.Application.Features.Roles;

using VoltHub.Application.Features.Roles.Dtos;
using VoltHub.Domain.Entities;

public static class RoleMappings
{
    public static RoleDto ToDto(this Role role, int userCount = 0) => new()
    {
        Id           = role.Id,
        Name         = role.Name,
        Description  = role.Description,
        IsSystemRole = role.IsSystemRole,
        CreatedAt    = role.CreatedAt,
        UserCount    = userCount,
        Permissions  = role.RolePermissions
            .Where(rolePermission => rolePermission.Permission is not null)
            .Select(rolePermission => rolePermission.Permission.Name)
            .OrderBy(name => name)
            .ToList()
    };
}
