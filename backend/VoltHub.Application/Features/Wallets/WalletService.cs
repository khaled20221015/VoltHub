namespace VoltHub.Application.Features.Wallets;

using Microsoft.Extensions.Logging;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Wallets.Dtos;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;

public class WalletService : IWalletService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICurrentUserService _currentUser;
    private readonly ILogger<WalletService> _logger;

    public WalletService(IUnitOfWork unitOfWork, ICurrentUserService currentUser, ILogger<WalletService> logger)
    {
        _unitOfWork  = unitOfWork;
        _currentUser = currentUser;
        _logger      = logger;
    }

    public async Task<WalletDto> GetMineAsync(CancellationToken cancellationToken = default)
    {
        var wallet = await GetOrOpenAsync(cancellationToken);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return wallet.ToDto();
    }

    public async Task<WalletDto> TopUpAsync(TopUpRequest request, CancellationToken cancellationToken = default)
    {
        var wallet = await GetOrOpenAsync(cancellationToken);

        var payment = wallet.TopUp(request.Amount, request.CardLast4);

        _unitOfWork.Wallets.Update(wallet);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "User {UserId} topped up {Amount} {Currency} (payment {PaymentId}). Balance is now {Balance}.",
            wallet.UserId, payment.Amount, BookingPolicy.Currency, payment.Id, wallet.Balance);

        return wallet.ToDto();
    }

    public Task<Wallet> GetOrOpenAsync(CancellationToken cancellationToken = default) =>
        GetOrOpenForUserAsync(_currentUser.RequireUserId(), cancellationToken);

    //

    public async Task<Wallet> GetOrOpenForUserAsync(int userId, CancellationToken cancellationToken = default)
    {
        var wallet = await _unitOfWork.Wallets.GetByUserIdAsync(userId, cancellationToken);

        if (wallet is not null)
        {
            return wallet;
        }

        var user = await _unitOfWork.Users.GetByIdAsync(userId, cancellationToken: cancellationToken)
                   ?? throw new NotFoundException("User", userId);

        var roles = await _unitOfWork.Users.GetRoleNamesAsync(userId, cancellationToken);

        var isDriver = roles.Any(role => string.Equals(role, RoleNames.EvDriver, StringComparison.OrdinalIgnoreCase));

        wallet        = Wallet.Open(isDriver ? Wallet.WelcomeCredit : 0m);
        wallet.UserId = user.Id;

        await _unitOfWork.Wallets.AddAsync(wallet, cancellationToken);

        _logger.LogInformation(
            "Opening a wallet for user {UserId} with {Balance} {Currency}; it is saved with the caller's changes.",
            user.Id, wallet.Balance, BookingPolicy.Currency);

        return wallet;
    }

    public async Task PaySettlementAsync(Booking booking, CancellationToken cancellationToken = default)
    {
        if (booking.OwnerPayout > 0)
        {
            if (booking.Charger is null)
            {
                throw new InvalidOperationException(
                    $"Booking {booking.Id} was loaded without its charger, so there is no Station Owner to pay. " +
                    "Add .Include(booking => booking.Charger) to the query that fetched it.");
            }

            var ownerWallet = await GetOrOpenForUserAsync(booking.Charger.OwnerId, cancellationToken);
            ownerWallet.Receive(booking.OwnerPayout, booking, PaymentMethods.Payout);
            _unitOfWork.Wallets.Update(ownerWallet);
        }

        if (booking.RefundAmount > 0)
        {
            var driverWallet = await GetOrOpenForUserAsync(booking.UserId, cancellationToken);
            driverWallet.Refund(booking.RefundAmount, booking);
            _unitOfWork.Wallets.Update(driverWallet);
        }
    }
}
