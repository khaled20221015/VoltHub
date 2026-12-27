namespace VoltHub.Application.Features.Auth.Dtos;

public class CurrentUserDto
{
    public int Id { get; set; }
    public string UserName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;

    public string? PhoneNumber { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public List<string> Roles { get; set; } = new();
    public List<string> Permissions { get; set; } = new();
}
