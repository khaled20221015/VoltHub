namespace VoltHub.Application.Common.Interfaces.Persistence;


public interface IUnitOfWork
{
    IUserRepository Users { get; }
    IRoleRepository Roles { get; }
    IPermissionRepository Permissions { get; }
    IRefreshTokenRepository RefreshTokens { get; }
    IPasswordResetCodeRepository PasswordResetCodes { get; }
    IChargerRepository Chargers { get; }
    IWalletRepository Wallets { get; }
    IBookingRepository Bookings { get; }
    ILedRepository Leds { get; }
    IRatingRepository Ratings { get; }

    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
