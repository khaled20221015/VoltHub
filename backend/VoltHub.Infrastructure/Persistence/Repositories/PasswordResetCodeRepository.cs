namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Domain.Entities;

public class PasswordResetCodeRepository : IPasswordResetCodeRepository
{
    private readonly VoltHubDbContext _context;

    public PasswordResetCodeRepository(VoltHubDbContext context) => _context = context;

    public Task<PasswordResetCode?> GetLatestForUserAsync(int userId, CancellationToken cancellationToken = default) =>
        _context.PasswordResetCodes
            .Where(code => code.UserId == userId)
            .OrderByDescending(code => code.CreatedAt)
            .ThenByDescending(code => code.Id)
            .FirstOrDefaultAsync(cancellationToken);

    public async Task AddAsync(PasswordResetCode code, CancellationToken cancellationToken = default) =>
        await _context.PasswordResetCodes.AddAsync(code, cancellationToken);

    public void Update(PasswordResetCode code) => _context.PasswordResetCodes.Update(code);

    public async Task RetireAllForUserAsync(int userId, DateTime utcNow, CancellationToken cancellationToken = default)
    {
        var open = await _context.PasswordResetCodes
            .Where(code => code.UserId == userId && code.UsedAt == null)
            .ToListAsync(cancellationToken);

        foreach (var code in open)
        {
            code.UsedAt = utcNow;
        }
    }
}
