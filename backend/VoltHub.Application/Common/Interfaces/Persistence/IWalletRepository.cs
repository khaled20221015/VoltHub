namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Domain.Entities;

public interface IWalletRepository
{
    Task<Wallet?> GetByUserIdAsync(int userId, CancellationToken cancellationToken = default);

    Task AddAsync(Wallet wallet, CancellationToken cancellationToken = default);

    void Update(Wallet wallet);
}
