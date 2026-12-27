namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Domain.Entities;

public class WalletRepository : IWalletRepository
{
    private readonly VoltHubDbContext _context;

    public WalletRepository(VoltHubDbContext context) => _context = context;

    public async Task<Wallet?> GetByUserIdAsync(int userId, CancellationToken cancellationToken = default) =>
        _context.Wallets.Local.FirstOrDefault(wallet => wallet.UserId == userId)
        ?? await _context.Wallets
            .Include(wallet => wallet.Payments
                .OrderByDescending(payment => payment.CreatedAt)
                .ThenByDescending(payment => payment.Id))
                .ThenInclude(payment => payment.Booking!)
                    .ThenInclude(booking => booking.Charger)
            .FirstOrDefaultAsync(wallet => wallet.UserId == userId, cancellationToken);

    public async Task AddAsync(Wallet wallet, CancellationToken cancellationToken = default) =>
        await _context.Wallets.AddAsync(wallet, cancellationToken);

    public void Update(Wallet wallet)
    {
        if (_context.Entry(wallet).State == EntityState.Detached)
        {
            _context.Wallets.Update(wallet);
        }
    }
}
