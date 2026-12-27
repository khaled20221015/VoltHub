namespace VoltHub.Application.Features.Users.Dtos;

public class UserDto
{
    public int Id { get; set; }
    public string UserName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public DateTime CreatedAt { get; set; }
    public List<RoleSummaryDto> Roles { get; set; } = new();
}

public class RoleSummaryDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
}
