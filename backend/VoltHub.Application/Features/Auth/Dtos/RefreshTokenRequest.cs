namespace VoltHub.Application.Features.Auth.Dtos;

using System.ComponentModel.DataAnnotations;

public class RefreshTokenRequest
{
    [Required]
    public string RefreshToken { get; set; } = string.Empty;
}
