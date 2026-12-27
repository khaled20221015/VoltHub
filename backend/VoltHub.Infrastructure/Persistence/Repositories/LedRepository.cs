namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Domain.Entities;

public class LedRepository : ILedRepository
{
    private readonly VoltHubDbContext _context;

    public LedRepository(VoltHubDbContext context) => _context = context;

    public async Task<IReadOnlyList<Led>> GetAllAsync(CancellationToken cancellationToken = default) =>
        await _context.Leds
            .AsNoTracking()
            .Include(led => led.Bay)
                .ThenInclude(bay => bay.Charger)
            .OrderBy(led => led.Id)
            .ToListAsync(cancellationToken);

    public async Task<Led?> GetByNameAsync(string name, CancellationToken cancellationToken = default)
    {
        var wanted = name.Trim().ToLowerInvariant();

        return await _context.Leds
            .AsNoTracking()
            .Include(led => led.Bay)
                .ThenInclude(bay => bay.Charger)
            .FirstOrDefaultAsync(led => led.Name == wanted, cancellationToken);
    }
}
