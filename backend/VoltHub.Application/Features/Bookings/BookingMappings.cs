namespace VoltHub.Application.Features.Bookings;

using VoltHub.Application.Features.Bookings.Dtos;
using VoltHub.Application.Features.Ratings;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public static class BookingMappings
{
    public static string ToClock(int minutesPastMidnight) =>
        $"{minutesPastMidnight / 60:00}:{minutesPastMidnight % 60:00}";

    public static BookingDto ToDto(this Booking booking, DateTime now, decimal? walletBalanceAfter = null) => new()
    {
        Id             = booking.Id,
        ChargerId      = booking.ChargerId,
        ChargerName    = booking.Charger?.Name ?? string.Empty,

        BayId       = booking.ChargingBayId,
        BayLabel    = booking.Bay?.Label ?? string.Empty,
        Speed       = booking.Bay?.Speed ?? default,
        PowerKw     = booking.Bay?.PowerKw ?? 0,
        PricePerKWh = booking.Bay?.PricePerKWh ?? 0,

        StartAt         = booking.StartAt,
        EndAt           = booking.EndAt,
        DurationMinutes = booking.DurationMinutes,

        EstimatedEnergyKWh = booking.EstimatedEnergyKWh,
        EstimatedCost      = booking.EstimatedCost,
        BookingFee         = booking.BookingFee,
        TotalCharged       = booking.TotalCharged,
        Currency           = BookingPolicy.Currency,

        AccessCode = booking.HoldsTheBay && now < booking.EndAt ? booking.AccessCode : null,

        Status       = booking.Status,

        IsMetered        = booking.IsMetered,
        IsCharging       = booking.IsCharging,
        AwaitingDecision = booking.AwaitsDriverDecision,
        ChargedSeconds   = booking.ChargedSecondsAt(now),
        BatteryFull      = booking.IsBatteryFull,

        CreatedAtUtc = DateTime.SpecifyKind(booking.CreatedAt, DateTimeKind.Utc),

        CanCancel    = booking.CanCancel(now),
        CancelledAt  = booking.CancelledAt,
        UsedMinutes  = booking.UsedMinutes,
        UsedCost     = booking.UsedCost,
        RefundAmount = booking.RefundAmount,

        SettledAt = booking.SettledAt,

        CanRate  = booking.CanBeRated && booking.RatingOf(RatingTarget.Station) is null,
        MyRating = booking.RatingOf(RatingTarget.Station)?.ToDto(),

        WalletBalanceAfter = walletBalanceAfter
    };
}
