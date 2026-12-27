namespace VoltHub.Application.Features.Users;

using VoltHub.Application.Features.Users.Dtos;
using VoltHub.Domain.Entities;

public static class UserMappings
{
    public static UserDto ToDto(this User user) => new()
    {
        Id          = user.Id,
        UserName    = user.UserName,
        Email       = user.Email,
        FullName    = user.FullName,
        PhoneNumber = user.PhoneNumber,
        CreatedAt   = user.CreatedAt,
        Roles       = user.UserRoles
            .Where(userRole => userRole.Role is not null)
            .Select(userRole => new RoleSummaryDto { Id = userRole.RoleId, Name = userRole.Role.Name })
            .OrderBy(role => role.Name)
            .ToList()
    };
}
