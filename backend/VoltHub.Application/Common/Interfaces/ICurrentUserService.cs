namespace VoltHub.Application.Common.Interfaces;


public interface ICurrentUserService
{
    int? UserId { get; }
    string? UserName { get; }
    string? IpAddress { get; }

    IReadOnlyList<string> Roles { get; }
}
