namespace VoltHub.Application.Features.Roles.Dtos;

using System.ComponentModel.DataAnnotations;

public class AssignPermissionsRequest
{
    [Required]
    public List<string> Permissions { get; set; } = new();
}
