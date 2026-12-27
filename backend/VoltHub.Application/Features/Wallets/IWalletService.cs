namespace VoltHub.Application.Features.Wallets;

using VoltHub.Application.Features.Wallets.Dtos;
using VoltHub.Domain.Entities;

public interface IWalletService
{
    Task<WalletDto> GetMineAsync(CancellationToken cancellationToken = default);

    Task<WalletDto> TopUpAsync(TopUpRequest request, CancellationToken cancellationToken = default);

    Task<Wallet> GetOrOpenAsync(CancellationToken cancellationToken = default);

    Task<Wallet> GetOrOpenForUserAsync(int userId, CancellationToken cancellationToken = default);

    Task PaySettlementAsync(Booking booking, CancellationToken cancellationToken = default);
}
