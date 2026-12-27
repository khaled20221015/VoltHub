namespace VoltHub.Application.Common.Interfaces;

using VoltHub.Application.Common.Security;
using VoltHub.Domain.Entities;

public interface ITokenService
{
    AccessToken CreateAccessToken(User user, IEnumerable<string> roles, IEnumerable<string> permissions);

    string CreateRefreshToken();

    int RefreshTokenLifetimeDays { get; }
}
