namespace VoltHub.Application.Features.Users.Dtos;

using System.ComponentModel.DataAnnotations;

public class AssignRolesRequest
{
    [Required]
    public List<int> RoleIds { get; set; } = new();
}
