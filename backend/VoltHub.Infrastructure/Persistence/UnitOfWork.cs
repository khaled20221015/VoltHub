namespace VoltHub.Infrastructure.Persistence;

using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Infrastructure.Persistence.Repositories;

public class UnitOfWork : IUnitOfWork
{
    private readonly VoltHubDbContext _context;

    private IUserRepository? _users;
    private IRoleRepository? _roles;
    private IPermissionRepository? _permissions;
    private IRefreshTokenRepository? _refreshTokens;
    private IPasswordResetCodeRepository? _passwordResetCodes;
    private IChargerRepository? _chargers;
    private IWalletRepository? _wallets;
    private IBookingRepository? _bookings;
    private ILedRepository? _leds;
    private IRatingRepository? _ratings;

    public UnitOfWork(VoltHubDbContext context) => _context = context;

    public IUserRepository Users => _users ??= new UserRepository(_context);

    public IRoleRepository Roles => _roles ??= new RoleRepository(_context);

    public IPermissionRepository Permissions => _permissions ??= new PermissionRepository(_context);

    public IRefreshTokenRepository RefreshTokens => _refreshTokens ??= new RefreshTokenRepository(_context);

    public IPasswordResetCodeRepository PasswordResetCodes => _passwordResetCodes ??= new PasswordResetCodeRepository(_context);

    public IChargerRepository Chargers => _chargers ??= new ChargerRepository(_context);

    public IWalletRepository Wallets => _wallets ??= new WalletRepository(_context);

    public IBookingRepository Bookings => _bookings ??= new BookingRepository(_context);

    public ILedRepository Leds => _leds ??= new LedRepository(_context);

    public IRatingRepository Ratings => _ratings ??= new RatingRepository(_context);

    public Task<int> SaveChangesAsync(CancellationToken cancellationToken = default) =>
        _context.SaveChangesAsync(cancellationToken);
}
