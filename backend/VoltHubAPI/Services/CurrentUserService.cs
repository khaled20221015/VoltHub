namespace VoltHubAPI.Services;

using System.Security.Claims;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Security;

public class CurrentUserService : ICurrentUserService
{
    private readonly IHttpContextAccessor _accessor;

    public CurrentUserService(IHttpContextAccessor accessor) => _accessor = accessor;

    private ClaimsPrincipal? User => _accessor.HttpContext?.User;

    public int? UserId =>
        int.TryParse(User?.FindFirstValue(VoltHubClaims.UserId), out var id) ? id : null;

    public string? UserName => User?.FindFirstValue(VoltHubClaims.UserName);

    public string? IpAddress => _accessor.HttpContext?.Connection.RemoteIpAddress?.ToString();

    public IReadOnlyList<string> Roles =>
        User?.FindAll(VoltHubClaims.Role).Select(claim => claim.Value).ToList()
        ?? (IReadOnlyList<string>)Array.Empty<string>();
}
