namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Domain.Entities;

public class RefreshTokenRepository : IRefreshTokenRepository
{
    private readonly VoltHubDbContext _context;

    public RefreshTokenRepository(VoltHubDbContext context) => _context = context;

    public Task<RefreshToken?> GetByTokenAsync(string token, CancellationToken cancellationToken = default) =>
        _context.RefreshTokens
            .Include(refreshToken => refreshToken.User)
            .FirstOrDefaultAsync(refreshToken => refreshToken.Token == token, cancellationToken);

    public async Task AddAsync(RefreshToken token, CancellationToken cancellationToken = default) =>
        await _context.RefreshTokens.AddAsync(token, cancellationToken);

    public void Update(RefreshToken token) => _context.RefreshTokens.Update(token);

    public async Task RevokeAllForUserAsync(int userId, DateTime utcNow, string? ipAddress, CancellationToken cancellationToken = default)
    {
        var active = await _context.RefreshTokens
            .Where(token => token.UserId == userId && token.RevokedAt == null && token.ExpiresAt > utcNow)
            .ToListAsync(cancellationToken);

        foreach (var token in active)
        {
            token.RevokedAt   = utcNow;
            token.RevokedByIp = ipAddress;
        }
    }
}
