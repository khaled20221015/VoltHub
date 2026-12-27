namespace VoltHub.Application.Features.Charging;

using Microsoft.Extensions.Logging;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Charging.Dtos;
using VoltHub.Application.Features.Ratings;
using VoltHub.Application.Features.Wallets;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class ChargingService : IChargingService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IWalletService _wallets;
    private readonly IDeviceClient _device;
    private readonly ICurrentUserService _currentUser;
    private readonly IDateTimeProvider _clock;
    private readonly ChargingBoardState _board;
    private readonly ILogger<ChargingService> _logger;

    public ChargingService(
        IUnitOfWork unitOfWork,
        IWalletService wallets,
        IDeviceClient device,
        ICurrentUserService currentUser,
        IDateTimeProvider clock,
        ChargingBoardState board,
        ILogger<ChargingService> logger)
    {
        _unitOfWork  = unitOfWork;
        _wallets     = wallets;
        _device      = device;
        _currentUser = currentUser;
        _clock       = clock;
        _board       = board;
        _logger      = logger;
    }

    public async Task<ChargingSessionDto> GetAsync(int bookingId, CancellationToken cancellationToken = default) =>
        ToDto(await MineAsync(bookingId, cancellationToken), _clock.LocalNow);

    public async Task<ChargingSessionDto> ContinueAsync(int bookingId, CancellationToken cancellationToken = default)
    {
        var booking = await MineAsync(bookingId, cancellationToken);

        if (!booking.HoldsTheBay)
        {
            throw new ConflictException("This booking is already finished, so there is nothing to carry on with.");
        }

        var now = _clock.LocalNow;

        booking.DisconnectedAt = null;

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "Driver {UserId} is carrying on with booking {BookingId} after the cable came out.",
            booking.UserId, booking.Id);

        return ToDto(booking, now);
    }

    public async Task<ChargingSessionDto> EndAsync(int bookingId, CancellationToken cancellationToken = default)
    {
        var booking = await MineAsync(bookingId, cancellationToken);

        if (!booking.HoldsTheBay)
        {
            throw new ConflictException("This booking is already finished.");
        }

        var now = _clock.LocalNow;

        await StopAsync(booking, now, batteryFull: false, cancellationToken);

        var wallet = await _wallets.GetOrOpenForUserAsync(booking.UserId, cancellationToken);

        return ToDto(booking, now, wallet.Balance);
    }

    public async Task StopAsync(
        Booking booking, DateTime now, bool batteryFull, CancellationToken cancellationToken = default)
    {
        await SwitchLampOffAsync(booking, cancellationToken);

        var refund = booking.EndEarly(now, batteryFull);

        await _wallets.PaySettlementAsync(booking, cancellationToken);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "Booking {BookingId} stopped after {Minutes} charged minute(s) of {Duration} ({Why}): " +
            "{Payout} to owner {OwnerId}, {Refund} {Currency} back to driver {UserId}.",
            booking.Id, booking.UsedMinutes, booking.DurationMinutes,
            batteryFull ? "the battery filled up" : "the driver ended it",
            booking.OwnerPayout, booking.Charger.OwnerId, refund, BookingPolicy.Currency, booking.UserId);
    }

    private async Task SwitchLampOffAsync(Booking booking, CancellationToken cancellationToken)
    {
        if (booking.Bay?.Led is not { } led) return;

        var reply = await _device.ChangeLedAsync(led.Name, false, cancellationToken);

        if (!reply.Reachable || reply.StatusCode is < 200 or >= 300)
        {
            _logger.LogWarning(
                "Could not switch the {Led} lamp off for booking {BookingId} (the board said {Status}). " +
                "The keypad worker will switch it off on its next pass.",
                led.Name, booking.Id, reply.StatusCode);
        }
    }

    private async Task<Booking> MineAsync(int bookingId, CancellationToken cancellationToken)
    {
        var userId = _currentUser.RequireUserId();

        var booking = await _unitOfWork.Bookings.GetByIdAsync(bookingId, cancellationToken)
                      ?? throw new NotFoundException("Booking", bookingId);

        if (booking.UserId != userId)
        {
            throw new NotFoundException("Booking", bookingId);
        }

        return booking;
    }

    private ChargingSessionDto ToDto(Booking booking, DateTime now, decimal? walletBalanceAfter = null)
    {
        var seconds = booking.ChargedSecondsAt(now);

        var energy = Math.Round((booking.Bay?.PowerKw ?? 0) * (seconds / 3600.0), 3, MidpointRounding.AwayFromZero);
        var spent  = Math.Round((booking.Bay?.PricePerKWh ?? 0) * (decimal)energy, 2, MidpointRounding.AwayFromZero);

        var full = ChargingPolicy.BatteryFullSeconds;

        return new ChargingSessionDto
        {
            BookingId   = booking.Id,
            ChargerName = booking.Charger?.Name ?? string.Empty,
            BayLabel    = booking.Bay?.Label ?? string.Empty,
            Led         = booking.Bay?.Led?.Name,

            PowerKw     = booking.Bay?.PowerKw ?? 0,
            PricePerKWh = booking.Bay?.PricePerKWh ?? 0,
            Currency    = BookingPolicy.Currency,

            StartAt   = booking.StartAt,
            EndAt     = booking.EndAt,
            ServerNow = now,

            Status    = booking.Status.ToString(),
            IsLive    = booking.HoldsTheBay,
            IsRunning = booking.HoldsTheBay && booking.StartAt <= now && now < booking.EndAt,

            IsMetered       = booking.IsMetered,
            IsCharging      = booking.IsCharging,
            ChargedSeconds  = seconds,
            EnergyKWh       = energy,
            Spent           = spent,
            BillableMinutes = booking.BillableMinutesAt(now),

            DurationMinutes    = booking.DurationMinutes,
            EstimatedEnergyKWh = booking.EstimatedEnergyKWh,
            EstimatedCost      = booking.EstimatedCost,
            BookingFee         = booking.BookingFee,
            TotalCharged       = booking.TotalCharged,
            RefundIfEndedNow   = booking.HoldsTheBay ? booking.RefundIfStoppedAt(now) : 0m,

            AwaitingDecision = booking.AwaitsDriverDecision,
            DisconnectedAt   = booking.AwaitsDriverDecision ? booking.DisconnectedAt : null,
            Message          = Describe(booking, now),

            BatteryPercent     = full <= 0 ? 0 : (int)Math.Min(100L, seconds * 100L / full),
            BatteryFullSeconds = full,

            BoardOnline = _board.Online,

            EndedAt      = booking.EndedAt,
            BatteryFull  = booking.IsBatteryFull,
            CancelledAt  = booking.CancelledAt,
            UsedMinutes  = booking.UsedMinutes,
            UsedCost     = booking.UsedCost,
            RefundAmount = booking.RefundAmount,
            SettledAt    = booking.SettledAt,

            CanRate  = booking.CanBeRated && booking.RatingOf(RatingTarget.Station) is null,
            MyRating = booking.RatingOf(RatingTarget.Station)?.ToDto(),

            WalletBalanceAfter = walletBalanceAfter
        };
    }

    private string Describe(Booking booking, DateTime now)
    {
        if (booking.IsBatteryFull)           return "The battery is full. Charging has stopped.";
        if (booking.EndedAt is not null)     return "You ended this session.";
        if (booking.CancelledAt is not null) return "This booking was cancelled.";
        if (!booking.HoldsTheBay)            return "This booking is finished.";

        if (booking.AwaitsDriverDecision)    return "The charger was unplugged from the car. Charging is paused.";

        if (booking.IsCharging)              return "Charging in progress.";

        if (now < booking.StartAt)           return $"Your slot starts at {booking.StartAt:HH:mm}.";
        if (now >= booking.EndAt)            return "Your slot has ended.";

        if (!_board.Online)                  return "The station is not answering, so the meter is paused.";

        if (!booking.IsMetered)
        {
            return "This bay does not report charging, so your whole slot is charged for.";
        }

        return booking.HasEverCharged
            ? "Charging is paused. Plug the charger back in to carry on."
            : "Type your keypad code at the station and press # to start charging.";
    }
}
