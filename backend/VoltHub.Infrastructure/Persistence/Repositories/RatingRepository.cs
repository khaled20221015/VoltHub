namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Ratings;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class RatingRepository : IRatingRepository
{
    private readonly VoltHubDbContext _context;

    public RatingRepository(VoltHubDbContext context) => _context = context;

    public async Task<IReadOnlyList<Rating>> GetLatestForStationAsync(
        int chargerId, int take, CancellationToken cancellationToken = default) =>
        await _context.Ratings
            .AsNoTracking()
            .Include(rating => rating.Author)
            .Include(rating => rating.Booking)
                .ThenInclude(booking => booking.Charger)
            .Where(rating => rating.Target == RatingTarget.Station && rating.Booking.ChargerId == chargerId)
            .OrderByDescending(rating => rating.CreatedAt)
            .ThenByDescending(rating => rating.Id)
            .Take(take)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<Rating>> GetLatestAboutDriverAsync(
        int driverId, int take, CancellationToken cancellationToken = default) =>
        await _context.Ratings
            .AsNoTracking()
            .Include(rating => rating.Author)
            .Include(rating => rating.Booking)
                .ThenInclude(booking => booking.Charger)
            .Where(rating => rating.Target == RatingTarget.Driver && rating.Booking.UserId == driverId)
            .OrderByDescending(rating => rating.CreatedAt)
            .ThenByDescending(rating => rating.Id)
            .Take(take)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyDictionary<int, RatingScore>> GetStationScoresAsync(
        IReadOnlyCollection<int> chargerIds, CancellationToken cancellationToken = default)
    {
        if (chargerIds.Count == 0)
        {
            return new Dictionary<int, RatingScore>();
        }

        var rows = await _context.Ratings
            .AsNoTracking()
            .Where(rating => rating.Target == RatingTarget.Station && chargerIds.Contains(rating.Booking.ChargerId))
            .GroupBy(rating => rating.Booking.ChargerId)
            .Select(group => new { Id = group.Key, Average = group.Average(rating => (double)rating.Stars), Count = group.Count() })
            .ToListAsync(cancellationToken);

        return rows.ToDictionary(row => row.Id, row => new RatingScore(row.Average, row.Count));
    }

    public async Task<IReadOnlyDictionary<int, RatingScore>> GetDriverScoresAsync(
        IReadOnlyCollection<int> driverIds, CancellationToken cancellationToken = default)
    {
        if (driverIds.Count == 0)
        {
            return new Dictionary<int, RatingScore>();
        }

        var rows = await _context.Ratings
            .AsNoTracking()
            .Where(rating => rating.Target == RatingTarget.Driver && driverIds.Contains(rating.Booking.UserId))
            .GroupBy(rating => rating.Booking.UserId)
            .Select(group => new { Id = group.Key, Average = group.Average(rating => (double)rating.Stars), Count = group.Count() })
            .ToListAsync(cancellationToken);

        return rows.ToDictionary(row => row.Id, row => new RatingScore(row.Average, row.Count));
    }
}
