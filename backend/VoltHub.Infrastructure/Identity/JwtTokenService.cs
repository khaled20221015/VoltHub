namespace VoltHub.Infrastructure.Identity;

using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Security;
using VoltHub.Domain.Entities;

public class JwtTokenService : ITokenService
{
    private readonly JwtSettings _settings;
    private readonly IDateTimeProvider _clock;

    public JwtTokenService(IOptions<JwtSettings> settings, IDateTimeProvider clock)
    {
        _settings = settings.Value;
        _clock    = clock;
    }

    public int RefreshTokenLifetimeDays => _settings.RefreshTokenDays;

    public AccessToken CreateAccessToken(User user, IEnumerable<string> roles, IEnumerable<string> permissions)
    {
        var issuedAt  = _clock.UtcNow;
        var expiresAt = issuedAt.AddMinutes(_settings.AccessTokenMinutes);

        var claims = new List<Claim>
        {
            new(VoltHubClaims.UserId, user.Id.ToString()),
            new(VoltHubClaims.UserName, user.UserName),
            new(VoltHubClaims.Email, user.Email),
            new(VoltHubClaims.FullName, user.FullName),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString())
        };

        claims.AddRange(roles.Select(role => new Claim(VoltHubClaims.Role, role)));
        claims.AddRange(permissions.Select(permission => new Claim(VoltHubClaims.Permission, permission)));

        var key         = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_settings.Key));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        var token = new JwtSecurityToken(
            issuer: _settings.Issuer,
            audience: _settings.Audience,
            claims: claims,
            notBefore: issuedAt,
            expires: expiresAt,
            signingCredentials: credentials);

        return new AccessToken(new JwtSecurityTokenHandler().WriteToken(token), expiresAt);
    }

    public string CreateRefreshToken() => Convert.ToBase64String(RandomNumberGenerator.GetBytes(64));
}
