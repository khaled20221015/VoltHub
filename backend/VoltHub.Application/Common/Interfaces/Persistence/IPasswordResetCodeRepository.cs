namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Domain.Entities;

public interface IPasswordResetCodeRepository
{
    Task<PasswordResetCode?> GetLatestForUserAsync(int userId, CancellationToken cancellationToken = default);

    Task AddAsync(PasswordResetCode code, CancellationToken cancellationToken = default);

    void Update(PasswordResetCode code);

    Task RetireAllForUserAsync(int userId, DateTime utcNow, CancellationToken cancellationToken = default);
}
