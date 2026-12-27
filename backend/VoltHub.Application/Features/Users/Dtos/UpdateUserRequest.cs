namespace VoltHub.Application.Features.Users.Dtos;

using System.ComponentModel.DataAnnotations;

public class UpdateUserRequest
{
    [Required, EmailAddress, StringLength(150)]
    public string Email { get; set; } = string.Empty;

    [Required, StringLength(150, MinimumLength = 3)]
    public string FullName { get; set; } = string.Empty;

    [Phone, StringLength(30)]
    public string? PhoneNumber { get; set; }

}
