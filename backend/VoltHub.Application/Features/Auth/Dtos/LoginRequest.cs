namespace VoltHub.Application.Features.Auth.Dtos;

using System.ComponentModel.DataAnnotations;

public class LoginRequest
{
    [Required, StringLength(150)]
    public string UserNameOrEmail { get; set; } = string.Empty;

    [Required, StringLength(100)]
    public string Password { get; set; } = string.Empty;
}
