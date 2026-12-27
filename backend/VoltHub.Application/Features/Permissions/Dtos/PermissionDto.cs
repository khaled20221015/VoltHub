namespace VoltHub.Application.Features.Permissions.Dtos;

public class PermissionDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Group { get; set; } = string.Empty;
    public string? Description { get; set; }
}

public class PermissionGroupDto
{
    public string Group { get; set; } = string.Empty;
    public List<PermissionDto> Permissions { get; set; } = new();
}
