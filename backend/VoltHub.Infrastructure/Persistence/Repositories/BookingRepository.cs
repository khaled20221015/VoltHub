namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class BookingRepository : IBookingRepository
{
    private readonly VoltHubDbContext _context;

    public BookingRepository(VoltHubDbContext context) => _context = context;

    public async Task<IReadOnlyList<Booking>> GetHoldingForChargerAsync(
        int chargerId, DateTime from, DateTime to, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .AsNoTracking()
            .Where(booking => booking.ChargerId == chargerId)
            .Where(BookingQueries.HoldsTheBay)
            .Where(booking => booking.StartAt < to && booking.EndAt > from)
            .OrderBy(booking => booking.StartAt)
            .ToListAsync(cancellationToken);

    public async Task<bool> HasOverlapAsync(
        int bayId, DateTime start, DateTime end, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .Where(booking => booking.ChargingBayId == bayId)
            .Where(BookingQueries.HoldsTheBay)
            .AnyAsync(booking => booking.StartAt < end && booking.EndAt > start, cancellationToken);

    public async Task<IReadOnlyList<Booking>> GetDueForSettlementAsync(DateTime now, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .Include(booking => booking.Charger)
            .Where(BookingQueries.HoldsTheBay)
            .Where(booking => booking.SettledAt == null && booking.EndAt <= now)
            .OrderBy(booking => booking.EndAt)
            .ToListAsync(cancellationToken);

    public async Task<Booking?> GetByIdAsync(int id, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .Include(booking => booking.Charger)
            .Include(booking => booking.Bay)
                .ThenInclude(bay => bay.Led)
            .Include(booking => booking.Ratings)
            .FirstOrDefaultAsync(booking => booking.Id == id, cancellationToken);

    public async Task<IReadOnlyList<Booking>> GetForOwnerAsync(
        int ownerId, DateTime from, DateTime to, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .AsNoTracking()
            .Include(booking => booking.Bay)
            .Where(booking => booking.Charger.OwnerId == ownerId)
            .Where(booking => booking.StartAt < to && booking.EndAt > from)
            .OrderBy(booking => booking.StartAt)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<Booking>> GetSettledForOwnerAsync(
        int ownerId, DateTime from, DateTime to, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .AsNoTracking()
            .Where(booking => booking.Charger.OwnerId == ownerId)
            .Where(booking => booking.SettledAt != null && booking.SettledAt >= from && booking.SettledAt <= to)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<Booking>> GetByUserAsync(int userId, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .AsNoTracking()
            .Include(booking => booking.Charger)
            .Include(booking => booking.Bay)
            .Include(booking => booking.Ratings)
            .Where(booking => booking.UserId == userId)
            .OrderByDescending(booking => booking.StartAt)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<Booking>> GetFinishedForOwnerAsync(
        int ownerId, int take, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .AsNoTracking()
            .Include(booking => booking.User)
            .Include(booking => booking.Charger)
            .Include(booking => booking.Bay)
            .Include(booking => booking.Ratings)
            .Where(booking => booking.Charger.OwnerId == ownerId)
            .Where(booking => booking.SettledAt != null && booking.UsedMinutes > 0)
            .OrderByDescending(booking => booking.SettledAt)
            .ThenByDescending(booking => booking.Id)
            .Take(take)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<Booking>> GetByUserBetweenAsync(
        int userId, DateTime from, DateTime to, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .AsNoTracking()
            .Include(booking => booking.Charger)
            .Where(booking => booking.UserId == userId)
            .Where(booking => booking.StartAt >= from && booking.StartAt < to)
            .OrderBy(booking => booking.StartAt)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<string>> GetLiveAccessCodesAsync(
        int chargerId, DateTime now, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .AsNoTracking()
            .Where(booking => booking.ChargerId == chargerId && booking.AccessCode != null)
            .Where(BookingQueries.HoldsTheBay)
            .Where(booking => booking.EndAt > now)
            .Select(booking => booking.AccessCode!)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<Booking>> GetRunningForBaysAsync(
        IReadOnlyCollection<int> bayIds, DateTime now, CancellationToken cancellationToken = default) =>
        await _context.Bookings
            .Include(booking => booking.Bay)
            .Include(booking => booking.Charger)
            .Where(booking => bayIds.Contains(booking.ChargingBayId))
            .Where(BookingQueries.RunningAt(now))
            .ToListAsync(cancellationToken);

    public async Task AddAsync(Booking booking, CancellationToken cancellationToken = default) =>
        await _context.Bookings.AddAsync(booking, cancellationToken);
}
