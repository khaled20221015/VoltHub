namespace VoltHub.Application.Features.Bookings;

using System.Security.Cryptography;
using Microsoft.Extensions.Logging;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Bookings.Dtos;
using VoltHub.Application.Features.Wallets;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class BookingService : IBookingService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IWalletService _wallets;
    private readonly ICurrentUserService _currentUser;
    private readonly IDateTimeProvider _clock;
    private readonly ILogger<BookingService> _logger;

    public BookingService(
        IUnitOfWork unitOfWork,
        IWalletService wallets,
        ICurrentUserService currentUser,
        IDateTimeProvider clock,
        ILogger<BookingService> logger)
    {
        _unitOfWork  = unitOfWork;
        _wallets     = wallets;
        _currentUser = currentUser;
        _clock       = clock;
        _logger      = logger;
    }

    public async Task<AvailabilityDto> GetAvailabilityAsync(
        int chargerId, DateOnly? date, CancellationToken cancellationToken = default)
    {
        var userId = _currentUser.RequireUserId();

        var charger = await _unitOfWork.Chargers.GetByIdAsync(chargerId, cancellationToken)
                      ?? throw new NotFoundException("Charger", chargerId);

        var now   = _clock.LocalNow;
        var today = DateOnly.FromDateTime(now);
        var day   = date ?? today;

        var dayStart = day.ToDateTime(TimeOnly.MinValue);
        var dayEnd   = dayStart.AddDays(1);

        var todayStart = today.ToDateTime(TimeOnly.MinValue);

        var holding = await _unitOfWork.Bookings.GetHoldingForChargerAsync(
            chargerId,
            dayStart < todayStart ? dayStart : todayStart,
            dayEnd > todayStart.AddDays(1) ? dayEnd : todayStart.AddDays(1),
            cancellationToken);

        var bookable = BookingSchedule.BookableRange(charger, day, now);

        return new AvailabilityDto
        {
            ChargerId    = charger.Id,
            ChargerName  = charger.Name,
            Date         = day.ToString("yyyy-MM-dd"),
            OpensAt      = BookingMappings.ToClock(charger.OpensAtMinutes),
            ClosesAt     = BookingMappings.ToClock(charger.ClosesAtMinutes),
            IsOpenAllDay = charger.IsOpenAllDay,
            ServerNow    = now,
            SlotMinutes  = BookingPolicy.SlotMinutes,
            MinMinutes   = BookingPolicy.MinMinutes,
            MaxMinutes   = BookingPolicy.MaxMinutes,
            MaxDaysAhead = BookingPolicy.MaxDaysAhead,
            BookingFee   = BookingPolicy.Fee,
            Currency     = BookingPolicy.Currency,

            Bays = charger.Bays
                .OrderBy(bay => bay.Id)
                .Select(bay =>
                {
                    var taken = holding
                        .Where(booking => booking.ChargingBayId == bay.Id)
                        .Where(booking => booking.StartAt < dayEnd && booking.EndAt > dayStart)
                        .OrderBy(booking => booking.StartAt)
                        .Select(booking => (Window: BookingSchedule.WindowOf(booking, day), Mine: booking.UserId == userId))
                        .ToList();

                    var free = BookingSchedule.IsOutOfService(charger, bay)
                        ? Array.Empty<BookingSchedule.TimeWindow>()
                        : BookingSchedule.FreeWindows(bookable, taken.Select(t => t.Window));

                    var (nowStatus, busyUntil) = BookingSchedule.NowStatus(charger, bay, holding, now);

                    return new BayAvailabilityDto
                    {
                        BayId       = bay.Id,
                        Label       = bay.Label,
                        Speed       = bay.Speed,
                        PowerKw     = bay.PowerKw,
                        PricePerKWh = bay.PricePerKWh,
                        NowStatus   = nowStatus,
                        BusyUntil   = busyUntil is { } until ? BookingMappings.ToClock(until) : null,

                        Free = free
                            .Select(window => new TimeWindowDto
                            {
                                From = BookingMappings.ToClock(window.From),
                                To   = BookingMappings.ToClock(window.To)
                            })
                            .ToList(),

                        Booked = taken
                            .Where(t => bookable is { } range && t.Window.To > range.From && t.Window.From < range.To)
                            .Select(t => new BookedWindowDto
                            {
                                From = BookingMappings.ToClock(t.Window.From),
                                To   = BookingMappings.ToClock(t.Window.To),
                                Mine = t.Mine
                            })
                            .ToList()
                    };
                })
                .ToList()
        };
    }

    public async Task<BookingDto> CreateAsync(CreateBookingRequest request, CancellationToken cancellationToken = default)
    {
        var userId = _currentUser.RequireUserId();

        if (!_currentUser.Roles.Contains(RoleNames.EvDriver))
        {
            throw new ForbiddenException("Only EV Driver accounts can book a bay.");
        }

        var bay = await _unitOfWork.Chargers.GetBayByIdAsync(request.BayId, cancellationToken)
                  ?? throw new NotFoundException("Charging bay", request.BayId);

        var charger = bay.Charger;

        var start = AsStationClock(request.StartAt);
        var end   = AsStationClock(request.EndAt);

        Validate(charger, bay, start, end);

        if (await _unitOfWork.Bookings.HasOverlapAsync(bay.Id, start, end, cancellationToken))
        {
            throw new ConflictException(
                $"{bay.Label} at {charger.Name} is already booked for part of that time. Pick another slot.");
        }

        var minutes = (int)(end - start).TotalMinutes;
        var quote   = bay.Quote(minutes);

        var wallet = await _wallets.GetOrOpenAsync(cancellationToken);

        var accessCode = bay.Led is null
            ? null
            : await NewAccessCodeAsync(charger.Id, cancellationToken);

        var booking = new Booking
        {
            UserId             = userId,
            ChargerId          = charger.Id,
            ChargingBayId      = bay.Id,
            StartAt            = start,
            EndAt              = end,
            Status             = BookingStatus.Confirmed,
            EstimatedEnergyKWh = quote.EnergyKWh,
            EstimatedCost      = quote.EstimatedCost,
            BookingFee         = quote.BookingFee,
            TotalCharged       = quote.Total,
            AccessCode         = accessCode,

            IsMetered          = bay.Led is not null
        };

        wallet.Pay(quote.Total, booking);

        var adminWallet = await PlatformWalletAsync(cancellationToken);
        adminWallet.Receive(quote.BookingFee, booking, PaymentMethods.Commission);

        await _unitOfWork.Bookings.AddAsync(booking, cancellationToken);
        _unitOfWork.Wallets.Update(wallet);
        _unitOfWork.Wallets.Update(adminWallet);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "User {UserId} booked bay {BayId} at charger {ChargerId} from {Start} to {End} for {Total} {Currency}; {Fee} commission to admin wallet {AdminWalletId}.",
            userId, bay.Id, charger.Id, start, end, quote.Total, BookingPolicy.Currency, quote.BookingFee, adminWallet.Id);

        if (accessCode is not null)
        {
            _logger.LogInformation(
                "Booking {BookingId} has a keypad code for the {Led} LED, working from {Start} to {End}.",
                booking.Id, bay.Led!.Name, start, end);
        }

        booking.Charger = charger;
        booking.Bay     = bay;

        return booking.ToDto(_clock.LocalNow, wallet.Balance);
    }

    public async Task<BookingDto> CancelAsync(int id, CancellationToken cancellationToken = default)
    {
        var userId = _currentUser.RequireUserId();

        var booking = await _unitOfWork.Bookings.GetByIdAsync(id, cancellationToken)
                      ?? throw new NotFoundException("Booking", id);

        if (booking.UserId != userId)
        {
            throw new NotFoundException("Booking", id);
        }

        var now = _clock.LocalNow;

        var refund = booking.Cancel(now);

        await _wallets.PaySettlementAsync(booking, cancellationToken);

        var wallet = await _wallets.GetOrOpenAsync(cancellationToken);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "User {UserId} cancelled booking {BookingId} after {Used} charged minute(s) of {Duration}: {Payout} to owner {OwnerId}, fee {Fee} kept by admin, refunded {Refund} {Currency}.",
            userId, booking.Id, booking.UsedMinutes, booking.DurationMinutes, booking.OwnerPayout, booking.Charger.OwnerId, booking.BookingFee, refund, BookingPolicy.Currency);

        return booking.ToDto(now, wallet.Balance);
    }

    public async Task<int> SettleFinishedAsync(CancellationToken cancellationToken = default)
    {
        var now = _clock.LocalNow;

        var due = await _unitOfWork.Bookings.GetDueForSettlementAsync(now, cancellationToken);

        if (due.Count == 0)
        {
            return 0;
        }

        var refunded = 0m;

        foreach (var booking in due)
        {
            booking.Complete(now);

            await _wallets.PaySettlementAsync(booking, cancellationToken);

            refunded += booking.RefundAmount;
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "Settled {Count} finished booking(s): charging cost paid out for the minutes that really charged, " +
            "{Refunded} {Currency} given back for minutes that did not.",
            due.Count, refunded, BookingPolicy.Currency);

        return due.Count;
    }

    private async Task<string> NewAccessCodeAsync(int chargerId, CancellationToken cancellationToken)
    {
        var taken = (await _unitOfWork.Bookings.GetLiveAccessCodesAsync(chargerId, _clock.LocalNow, cancellationToken))
            .ToHashSet();

        string code;

        do
        {
            code = RandomNumberGenerator.GetInt32(0, 1_000_000).ToString("D6");
        }
        while (taken.Contains(code));

        return code;
    }

    private async Task<Wallet> PlatformWalletAsync(CancellationToken cancellationToken)
    {
        var adminId = await _unitOfWork.Users.GetPlatformAdminIdAsync(cancellationToken)
                      ?? throw new ConflictException(
                          "No administrator account exists to receive the booking fee. Restart the API so the seeder creates one.");

        return await _wallets.GetOrOpenForUserAsync(adminId, cancellationToken);
    }

    public async Task<IReadOnlyList<BookingDto>> GetMineAsync(CancellationToken cancellationToken = default)
    {
        var userId = _currentUser.RequireUserId();

        var bookings = await _unitOfWork.Bookings.GetByUserAsync(userId, cancellationToken);

        var now = _clock.LocalNow;

        return bookings.Select(booking => booking.ToDto(now)).ToList();
    }

    private void Validate(Charger charger, ChargingBay bay, DateTime start, DateTime end)
    {
        var errors = new Dictionary<string, string[]>();

        if (charger.Approval != ApprovalStatus.Approved)
        {
            errors[nameof(CreateBookingRequest.BayId)] = new[] { "This charger is not on the map yet." };
        }
        else if (charger.Status == ChargerStatus.Offline || bay.Status == ChargerStatus.Offline)
        {
            errors[nameof(CreateBookingRequest.BayId)] = new[] { $"{bay.Label} at {charger.Name} is out of order." };
        }

        var minutes = (end - start).TotalMinutes;

        if (end <= start)
        {
            errors[nameof(CreateBookingRequest.EndAt)] = new[] { "The end has to come after the start." };
        }
        else if (minutes < BookingPolicy.MinMinutes || minutes > BookingPolicy.MaxMinutes)
        {
            errors[nameof(CreateBookingRequest.EndAt)] = new[]
            {
                $"A booking is between {Describe(BookingPolicy.MinMinutes)} and {Describe(BookingPolicy.MaxMinutes)}."
            };
        }
        else if (minutes % BookingPolicy.SlotMinutes != 0
                 || start.Minute % BookingPolicy.SlotMinutes != 0
                 || start.Second != 0
                 || start.Millisecond != 0)
        {
            errors[nameof(CreateBookingRequest.StartAt)] = new[]
            {
                $"Bookings start and end on a {BookingPolicy.SlotMinutes} minute mark, like 10:00, 10:15, 10:30 or 10:45."
            };
        }

        var now = _clock.LocalNow;

        if (start < now)
        {
            errors[nameof(CreateBookingRequest.StartAt)] = new[] { "That time has already passed." };
        }
        else if (start.Date > now.Date.AddDays(BookingPolicy.MaxDaysAhead))
        {
            errors[nameof(CreateBookingRequest.StartAt)] = new[]
            {
                $"You can book up to {BookingPolicy.MaxDaysAhead} days ahead."
            };
        }

        var endsAtMidnight = end == start.Date.AddDays(1);

        if (!endsAtMidnight && end.Date != start.Date)
        {
            errors[nameof(CreateBookingRequest.EndAt)] = new[] { "A booking cannot run past midnight." };
        }
        else if (end > start)
        {
            var startMinutes = (int)start.TimeOfDay.TotalMinutes;
            var endMinutes   = endsAtMidnight ? Charger.MinutesPerDay : (int)end.TimeOfDay.TotalMinutes;

            if (!charger.IsOpenBetween(startMinutes, endMinutes))
            {
                errors[nameof(CreateBookingRequest.StartAt)] = new[]
                {
                    $"{charger.Name} takes bookings from {BookingMappings.ToClock(charger.OpensAtMinutes)} " +
                    $"to {BookingMappings.ToClock(charger.ClosesAtMinutes)}."
                };
            }
        }

        if (errors.Count > 0)
        {
            throw new AppValidationException(errors);
        }
    }

    private static string Describe(int minutes) => minutes switch
    {
        1                     => "1 minute",
        < 60                  => $"{minutes} minutes",
        60                    => "1 hour",
        _ when minutes % 60 == 0 => $"{minutes / 60} hours",
        _                     => $"{minutes} minutes"
    };

    private static DateTime AsStationClock(DateTime value) =>
        value.Kind == DateTimeKind.Utc
            ? DateTime.SpecifyKind(value.ToLocalTime(), DateTimeKind.Unspecified)
            : DateTime.SpecifyKind(value, DateTimeKind.Unspecified);
}
