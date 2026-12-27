namespace VoltHub.Application.Features.Users.Dtos;

using System.ComponentModel.DataAnnotations;

public class ResetPasswordRequest
{
    [Required, StringLength(100, MinimumLength = 6)]
    public string NewPassword { get; set; } = string.Empty;
}
