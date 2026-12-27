namespace VoltHub.Application.Features.Roles.Dtos;

using VoltHub.Application.Common.Models;

public class RoleFilter : PagedRequest
{
    public bool? IsSystemRole { get; set; }
}
