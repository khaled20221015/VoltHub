namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Domain.Entities;

public interface IRefreshTokenRepository
{
    Task<RefreshToken?> GetByTokenAsync(string token, CancellationToken cancellationToken = default);

    Task AddAsync(RefreshToken token, CancellationToken cancellationToken = default);

    void Update(RefreshToken token);

    Task RevokeAllForUserAsync(int userId, DateTime utcNow, string? ipAddress, CancellationToken cancellationToken = default);
}
