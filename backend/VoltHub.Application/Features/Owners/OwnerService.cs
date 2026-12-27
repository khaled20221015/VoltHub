namespace VoltHub.Application.Features.Owners;

using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Bookings;
using VoltHub.Application.Features.Owners.Dtos;
using VoltHub.Application.Features.Ratings;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class OwnerService : IOwnerService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICurrentUserService _currentUser;
    private readonly IDateTimeProvider _clock;

    public OwnerService(IUnitOfWork unitOfWork, ICurrentUserService currentUser, IDateTimeProvider clock)
    {
        _unitOfWork  = unitOfWork;
        _currentUser = currentUser;
        _clock       = clock;
    }

    public async Task<OwnerStatusDto> GetStatusAsync(CancellationToken cancellationToken = default)
    {
        var ownerId = _currentUser.RequireUserId();

        var now        = _clock.LocalNow;
        var todayStart = now.Date;
        var todayEnd   = todayStart.AddDays(1);

        var places = await _unitOfWork.Chargers.GetByOwnerAsync(ownerId, cancellationToken);
        var today  = await _unitOfWork.Bookings.GetForOwnerAsync(ownerId, todayStart, todayEnd, cancellationToken);

        var approved = places.Count(place => place.Approval == ApprovalStatus.Approved);

        var scores = await _unitOfWork.Ratings.GetStationScoresAsync(
            places.Select(place => place.Id).ToList(), cancellationToken);

        return new OwnerStatusDto
        {
            ServerNow          = now,
            ApprovedPlaces     = approved,
            DashboardMinPlaces = StationOwnerPolicy.DashboardMinPlaces,
            DashboardUnlocked  = approved >= StationOwnerPolicy.DashboardMinPlaces,

            Places = places
                .OrderBy(place => place.Approval == ApprovalStatus.Approved ? 0 : 1)
                .ThenBy(place => place.Name)
                .Select(place => ToStatus(
                    place,
                    today.Where(booking => booking.ChargerId == place.Id).ToList(),
                    now,
                    scores.GetValueOrDefault(place.Id)))
                .ToList()
        };
    }

    public async Task<OwnerDashboardDto> GetDashboardAsync(CancellationToken cancellationToken = default)
    {
        var ownerId = _currentUser.RequireUserId();

        var now        = _clock.LocalNow;
        var monthStart = new DateTime(now.Year, now.Month, 1);

        var places = (await _unitOfWork.Chargers.GetByOwnerAsync(ownerId, cancellationToken))
            .Where(place => place.Approval == ApprovalStatus.Approved)
            .ToList();

        if (places.Count < StationOwnerPolicy.DashboardMinPlaces)
        {
            throw new AppValidationException(new Dictionary<string, string[]>
            {
                ["Dashboard"] = new[]
                {
                    $"The dashboard opens once you run {StationOwnerPolicy.DashboardMinPlaces} or more approved " +
                    $"stations and homes. You run {places.Count}."
                }
            });
        }

        var settled = await _unitOfWork.Bookings.GetSettledForOwnerAsync(ownerId, monthStart, now, cancellationToken);

        var thisMonth = await _unitOfWork.Bookings.GetForOwnerAsync(ownerId, monthStart, now, cancellationToken);

        var rows = places
            .Select(place =>
            {
                var paid = settled
                    .Where(booking => booking.ChargerId == place.Id && booking.OwnerPayout > 0)
                    .ToList();

                return new PlaceEarningsDto
                {
                    ChargerId = place.Id,
                    Name      = place.Name,
                    Type      = place.Type,
                    Earnings  = paid.Sum(booking => booking.OwnerPayout),
                    Bookings  = paid.Count
                };
            })
            .OrderByDescending(row => row.Earnings)
            .ThenBy(row => row.Name)
            .ToList();

        return new OwnerDashboardDto
        {
            From          = monthStart.ToString("yyyy-MM-dd"),
            To            = now.ToString("yyyy-MM-dd"),
            Currency      = BookingPolicy.Currency,
            TotalEarnings = rows.Sum(row => row.Earnings),
            TotalBookings = rows.Sum(row => row.Bookings),
            Places        = rows,
            BusyHours     = BusyHours(thisMonth, monthStart, now),
            TotalBays     = places.Sum(place => place.Bays.Count)
        };
    }

    public static List<double> BusyHours(IEnumerable<Booking> bookings, DateTime monthStart, DateTime now)
    {
        var bookedMinutes = new double[24];
        var daysCounted   = new int[24];

        var cutoff = now.Date.AddHours(now.Hour);

        for (var day = monthStart; day < cutoff; day = day.AddDays(1))
        {
            for (var hour = 0; hour < 24; hour++)
            {
                if (day.AddHours(hour + 1) <= cutoff)
                {
                    daysCounted[hour]++;
                }
            }
        }

        foreach (var booking in bookings)
        {
            var start = booking.StartAt < monthStart ? monthStart : booking.StartAt;

            var end = booking.Status == BookingStatus.Cancelled
                ? booking.CancelledAt ?? booking.StartAt
                : booking.EndAt;

            if (end > booking.EndAt) end = booking.EndAt;
            if (end > cutoff) end = cutoff;

            for (var slot = start.Date.AddHours(start.Hour); slot < end; slot = slot.AddHours(1))
            {
                var from = start > slot ? start : slot;
                var to   = end < slot.AddHours(1) ? end : slot.AddHours(1);

                if (to > from)
                {
                    bookedMinutes[slot.Hour] += (to - from).TotalMinutes;
                }
            }
        }

        return Enumerable.Range(0, 24)
            .Select(hour => daysCounted[hour] == 0
                ? 0
                : Math.Round(bookedMinutes[hour] / 60.0 / daysCounted[hour], 2))
            .ToList();
    }

    private static OwnerPlaceDto ToStatus(Charger place, IReadOnlyList<Booking> today, DateTime now, RatingScore? score)
    {
        var isApproved = place.Approval == ApprovalStatus.Approved;
        var holding    = today.Where(booking => booking.HoldsTheBay).ToList();

        var next = holding
            .Where(booking => booking.StartAt > now && booking.StartAt.Date == now.Date)
            .OrderBy(booking => booking.StartAt)
            .FirstOrDefault();

        return new OwnerPlaceDto
        {
            ChargerId  = place.Id,
            Name       = place.Name,
            Type       = place.Type,
            Address    = place.Address,
            Approval   = place.Approval,
            OpensAt    = BookingMappings.ToClock(place.OpensAtMinutes),
            ClosesAt   = BookingMappings.ToClock(place.ClosesAtMinutes),

            Bays = place.Bays
                .OrderBy(bay => bay.Id)
                .Select(bay =>
                {
                    var (status, busyUntil) = isApproved
                        ? BookingSchedule.NowStatus(place, bay, holding, now)
                        : ((BayNowStatus?)null, (int?)null);

                    return new OwnerBayDto
                    {
                        BayId       = bay.Id,
                        Label       = bay.Label,
                        Speed       = bay.Speed,
                        PowerKw     = bay.PowerKw,
                        PricePerKWh = bay.PricePerKWh,
                        NowStatus   = status,
                        BusyUntil   = busyUntil is { } until ? BookingMappings.ToClock(until) : null
                    };
                })
                .ToList(),

            BookingsToday = today.Count(booking =>
                booking.Status != BookingStatus.Cancelled && booking.StartAt.Date == now.Date),

            NextBooking = next is null
                ? null
                : new NextBookingDto
                {
                    BayLabel = next.Bay?.Label ?? string.Empty,
                    From     = BookingMappings.ToClock((int)next.StartAt.TimeOfDay.TotalMinutes),
                    To       = BookingMappings.ToClock((int)(next.EndAt - next.StartAt.Date).TotalMinutes)
                },

            AverageStars = score is null ? null : Math.Round(score.Average, 1, MidpointRounding.AwayFromZero),
            RatingCount  = score?.Count ?? 0
        };
    }
}
