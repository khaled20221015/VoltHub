namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Chargers.Dtos;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class ChargerRepository : IChargerRepository
{
    private readonly VoltHubDbContext _context;

    public ChargerRepository(VoltHubDbContext context) => _context = context;

    public async Task<IReadOnlyList<Charger>> GetAsync(ChargerFilter filter, CancellationToken cancellationToken = default)
    {
        var query = _context.Chargers
            .AsNoTracking()
            .Include(charger => charger.Owner)
            .Include(charger => charger.Bays)
            .AsQueryable();

        if (filter.Type.HasValue)
        {
            query = query.Where(charger => charger.Type == filter.Type.Value);
        }

        if (filter.Approval.HasValue)
        {
            query = query.Where(charger => charger.Approval == filter.Approval.Value);
        }

        if (!string.IsNullOrWhiteSpace(filter.Search))
        {
            var search = filter.Search.Trim();

            query = query.Where(charger =>
                EF.Functions.Like(charger.Name, $"%{search}%") ||
                (charger.Address != null && EF.Functions.Like(charger.Address, $"%{search}%")));
        }

        if (filter is { Latitude: not null, Longitude: not null, RadiusKm: not null })
        {
            var latSpan = filter.RadiusKm.Value / 111.0;
            var lngSpan = latSpan / Math.Max(0.01, Math.Cos(filter.Latitude.Value * Math.PI / 180));

            query = query.Where(charger =>
                charger.Latitude >= filter.Latitude.Value - latSpan &&
                charger.Latitude <= filter.Latitude.Value + latSpan &&
                charger.Longitude >= filter.Longitude.Value - lngSpan &&
                charger.Longitude <= filter.Longitude.Value + lngSpan);
        }

        return await query.ToListAsync(cancellationToken);
    }

    public async Task<Charger?> GetByIdAsync(int id, CancellationToken cancellationToken = default) =>
        await _context.Chargers
            .Include(charger => charger.Owner)
            .Include(charger => charger.ReviewedBy)
            .Include(charger => charger.Bays)
            .FirstOrDefaultAsync(charger => charger.Id == id, cancellationToken);

    public async Task<ChargingBay?> GetBayByIdAsync(int bayId, CancellationToken cancellationToken = default) =>
        await _context.ChargingBays
            .Include(bay => bay.Charger)
            .Include(bay => bay.Led)
            .FirstOrDefaultAsync(bay => bay.Id == bayId, cancellationToken);

    public async Task<IReadOnlyList<Charger>> GetAwaitingReviewAsync(CancellationToken cancellationToken = default) =>
        await _context.Chargers
            .AsNoTracking()
            .Include(charger => charger.Owner)
            .Include(charger => charger.Bays)
            .Where(charger => charger.Approval == ApprovalStatus.Pending)
            .OrderBy(charger => charger.CreatedAt)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<Charger>> GetByOwnerAsync(int ownerId, CancellationToken cancellationToken = default) =>
        await _context.Chargers
            .AsNoTracking()
            .Include(charger => charger.Owner)
            .Include(charger => charger.ReviewedBy)
            .Include(charger => charger.Bays)
            .Where(charger => charger.OwnerId == ownerId)
            .OrderByDescending(charger => charger.CreatedAt)
            .ToListAsync(cancellationToken);

    public async Task AddAsync(Charger charger, CancellationToken cancellationToken = default) =>
        await _context.Chargers.AddAsync(charger, cancellationToken);

    public void Update(Charger charger) => _context.Chargers.Update(charger);

}
