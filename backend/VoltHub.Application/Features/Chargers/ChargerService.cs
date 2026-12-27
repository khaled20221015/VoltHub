namespace VoltHub.Application.Features.Chargers;

using VoltHub.Application.Common;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Chargers.Dtos;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class ChargerService : IChargerService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICurrentUserService _currentUser;

    public ChargerService(IUnitOfWork unitOfWork, ICurrentUserService currentUser)
    {
        _unitOfWork = unitOfWork;
        _currentUser = currentUser;
    }

    public async Task<IReadOnlyList<ChargerDto>> GetAsync(
        ChargerFilter filter,
        CancellationToken cancellationToken = default)
    {
        filter.Approval = ApprovalStatus.Approved;

        var chargers = await _unitOfWork.Chargers.GetAsync(filter, cancellationToken);

        if (filter.Latitude is not { } lat || filter.Longitude is not { } lng)
        {
            return chargers
                .OrderBy(charger => charger.Name)
                .Select(charger => charger.ToDto())
                .ToList();
        }

        var withDistance = chargers
            .Select(charger => (
                charger,
                km: GeoDistance.Between(lat, lng, charger.Latitude, charger.Longitude)))
            .Where(pair => filter.RadiusKm is not { } radius || pair.km <= radius)
            .OrderBy(pair => pair.km)
            .Select(pair => pair.charger.ToDto(Math.Round(pair.km, 1)))
            .ToList();

        return withDistance;
    }

    public async Task<ChargerDto> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        var charger = await _unitOfWork.Chargers.GetByIdAsync(id, cancellationToken)
                      ?? throw new NotFoundException("Charger", id);

        return charger.ToDto();
    }

    public async Task<IReadOnlyList<ChargerDto>> GetMineAsync(CancellationToken cancellationToken = default)
    {
        var ownerId = _currentUser.RequireUserId();

        var chargers = await _unitOfWork.Chargers.GetByOwnerAsync(ownerId, cancellationToken);

        return chargers.Select(charger => charger.ToDto()).ToList();
    }

    public async Task<ChargerDto> CreateAsync(
        CreateChargerRequest request,
        CancellationToken cancellationToken = default)
    {
        var ownerId = _currentUser.RequireUserId();

        Validate(request);

        Charger charger = request.Type switch
        {
            ChargerType.Station => new ChargingStation(),
            ChargerType.Home    => new HomeCharger(),
            _ => throw new AppValidationException(new Dictionary<string, string[]>
            {
                [nameof(request.Type)] = new[] { "Choose Station or Home." }
            })
        };

        charger.Name      = request.Name.Trim();
        charger.Address   = string.IsNullOrWhiteSpace(request.Address) ? null : request.Address.Trim();
        charger.Latitude  = request.Latitude;
        charger.Longitude = request.Longitude;
        charger.Status    = ChargerStatus.Available;
        charger.OwnerId   = ownerId;

        charger.OpensAtMinutes  = ParseClock(request.OpensAt) ?? 0;
        charger.ClosesAtMinutes = ParseClock(request.ClosesAt) ?? Charger.MinutesPerDay;

        charger.Approval  = ApprovalStatus.Pending;

        charger.Bays = request.Bays
            .Select((bay, index) => new ChargingBay
            {
                Label = string.IsNullOrWhiteSpace(bay.Label)
                    ? $"Bay {index + 1}"
                    : bay.Label.Trim(),
                Speed       = bay.Speed,
                PricePerKWh = bay.PricePerKWh,
                PowerKw     = bay.PowerKw,
                Status      = ChargerStatus.Available
            })
            .ToList();

        await _unitOfWork.Chargers.AddAsync(charger, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return await GetByIdAsync(charger.Id, cancellationToken);
    }

    public async Task<IReadOnlyList<ChargerDto>> GetAwaitingReviewAsync(
        CancellationToken cancellationToken = default)
    {
        var waiting = await _unitOfWork.Chargers.GetAwaitingReviewAsync(cancellationToken);

        return waiting.Select(charger => charger.ToDto()).ToList();
    }

    public async Task<ChargerDto> ReviewAsync(
        int id,
        ReviewChargerRequest request,
        CancellationToken cancellationToken = default)
    {
        var adminId = _currentUser.RequireUserId();

        var charger = await _unitOfWork.Chargers.GetByIdAsync(id, cancellationToken)
                      ?? throw new NotFoundException("Charger", id);

        if (charger.Approval != ApprovalStatus.Pending)
        {
            throw new AppValidationException(new Dictionary<string, string[]>
            {
                ["Approval"] = new[]
                {
                    $"This one was already {charger.Approval.ToString().ToLowerInvariant()}."
                }
            });
        }

        charger.Approval     = request.Approve ? ApprovalStatus.Approved : ApprovalStatus.Rejected;
        charger.ReviewedById = adminId;
        charger.ReviewedAt   = DateTime.UtcNow;

        _unitOfWork.Chargers.Update(charger);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return await GetByIdAsync(charger.Id, cancellationToken);
    }

    private static void Validate(CreateChargerRequest request)
    {
        var problems = new Dictionary<string, string[]>();

        if (request.Bays.Count == 0)
        {
            problems[nameof(request.Bays)] = new[] { "Add at least one charging bay." };
        }
        else if (request.Type == ChargerType.Home && request.Bays.Count > 1)
        {
            problems[nameof(request.Bays)] = new[] { "A home has one charger, not several." };
        }

        if (request.Bays.Any(bay => bay.PricePerKWh <= 0))
        {
            problems["Bays.PricePerKWh"] = new[] { "Every bay needs a price per kWh." };
        }

        var opens  = ParseClock(request.OpensAt);
        var closes = ParseClock(request.ClosesAt);

        if (request.OpensAt is not null && opens is null)
        {
            problems[nameof(request.OpensAt)] = new[] { "Use HH:mm, like 06:00 or 06:45." };
        }

        if (request.ClosesAt is not null && closes is null)
        {
            problems[nameof(request.ClosesAt)] = new[] { "Use HH:mm, like 22:45, or 24:00 for midnight." };
        }

        if (opens is not null && (opens % BookingPolicy.SlotMinutes != 0 || opens >= Charger.MinutesPerDay))
        {
            problems[nameof(request.OpensAt)] = new[] { "Pick a quarter hour before midnight, like 06:00, 06:15, 06:30 or 06:45." };
        }

        if (closes is not null && (closes % BookingPolicy.SlotMinutes != 0 || closes == 0))
        {
            problems[nameof(request.ClosesAt)] = new[] { "Pick a quarter hour, like 22:00, 22:15, 22:30 or 22:45, or 24:00 for midnight." };
        }

        if (opens is not null && closes is not null && closes <= opens)
        {
            problems[nameof(request.ClosesAt)] = new[] { "Closing time has to come after opening time." };
        }

        if (problems.Count > 0)
        {
            throw new AppValidationException(problems);
        }
    }

    private static int? ParseClock(string? clock)
    {
        if (string.IsNullOrWhiteSpace(clock)) return null;

        var parts = clock.Trim().Split(':');

        if (parts.Length != 2
            || !int.TryParse(parts[0], out var hours)
            || !int.TryParse(parts[1], out var minutes))
        {
            return null;
        }

        var total = hours * 60 + minutes;

        if (hours < 0 || minutes is < 0 or > 59 || total > Charger.MinutesPerDay)
        {
            return null;
        }

        return total;
    }
}
