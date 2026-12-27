namespace VoltHub.Application.Features.Roles.Dtos;

using System.ComponentModel.DataAnnotations;

public class UpdateRoleRequest
{
    [Required, StringLength(50, MinimumLength = 3)]
    public string Name { get; set; } = string.Empty;

    [StringLength(250)]
    public string? Description { get; set; }
}
