namespace VoltHub.Application.Features.Drivers;

using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Drivers.Dtos;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;

public class DriverService : IDriverService
{
    private const DayOfWeek WeekStartsOn = DayOfWeek.Saturday;

    private const int MinimumDays = 30;

    private readonly IUnitOfWork _unitOfWork;
    private readonly ICurrentUserService _currentUser;
    private readonly IDateTimeProvider _clock;

    public DriverService(IUnitOfWork unitOfWork, ICurrentUserService currentUser, IDateTimeProvider clock)
    {
        _unitOfWork  = unitOfWork;
        _currentUser = currentUser;
        _clock       = clock;
    }

    public async Task<DriverSpendingDto> GetSpendingAsync(CancellationToken cancellationToken = default)
    {
        var userId = _currentUser.RequireUserId();

        var now        = _clock.LocalNow;
        var today      = now.Date;
        var weekStart  = StartOfWeek(today);
        var monthStart = new DateTime(today.Year, today.Month, 1);

        var earliest = today.AddDays(-(MinimumDays - 1));
        var from     = monthStart < earliest ? monthStart : earliest;

        var bookings = await _unitOfWork.Bookings.GetByUserBetweenAsync(
            userId, from, today.AddDays(1), cancellationToken);

        var days = new List<DailySpendDto>();

        for (var day = from; day <= today; day = day.AddDays(1))
        {
            var onThisDay = bookings.Where(booking => booking.StartAt.Date == day).ToList();

            days.Add(new DailySpendDto
            {
                Date      = day.ToString("yyyy-MM-dd"),
                Spent     = onThisDay.Sum(SpentOn),
                Charging  = onThisDay.Sum(ChargingPaidOn),
                Fees      = onThisDay.Sum(booking => booking.BookingFee),
                Sessions  = onThisDay.Count,
                EnergyKWh = Math.Round(onThisDay.Sum(EnergyOn), 3, MidpointRounding.AwayFromZero)
            });
        }

        var thisMonth = bookings.Where(booking => booking.StartAt.Date >= monthStart).ToList();

        return new DriverSpendingDto
        {
            Currency = BookingPolicy.Currency,

            Today     = SumFrom(days, today),
            ThisWeek  = SumFrom(days, weekStart),
            ThisMonth = SumFrom(days, monthStart),

            WeekStart  = weekStart.ToString("yyyy-MM-dd"),
            MonthStart = monthStart.ToString("yyyy-MM-dd"),

            Days = days,

            Stations = thisMonth
                .GroupBy(booking => new { booking.ChargerId, Name = booking.Charger?.Name ?? string.Empty })
                .Select(group => new StationSpendDto
                {
                    ChargerId = group.Key.ChargerId,
                    Name      = group.Key.Name,
                    Spent     = group.Sum(SpentOn),
                    Sessions  = group.Count()
                })
                .OrderByDescending(station => station.Spent)
                .ThenBy(station => station.Name)
                .ToList(),

            MonthCharging  = thisMonth.Sum(ChargingPaidOn),
            MonthFees      = thisMonth.Sum(booking => booking.BookingFee),
            MonthRefunded  = thisMonth.Sum(booking => booking.RefundAmount),
            MonthSessions  = thisMonth.Count,
            MonthEnergyKWh = Math.Round(thisMonth.Sum(EnergyOn), 3, MidpointRounding.AwayFromZero)
        };
    }

    private static decimal SumFrom(IEnumerable<DailySpendDto> days, DateTime start)
    {
        var first = start.ToString("yyyy-MM-dd");

        return days
            .Where(day => string.CompareOrdinal(day.Date, first) >= 0)
            .Sum(day => day.Spent);
    }

    private static decimal ChargingPaidOn(Booking booking) =>
        booking.EstimatedCost - booking.RefundAmount;

    private static decimal SpentOn(Booking booking) => ChargingPaidOn(booking) + booking.BookingFee;

    private static double EnergyOn(Booking booking)
    {
        if (booking.EstimatedCost <= 0) return 0;

        return booking.EstimatedEnergyKWh * (double)(ChargingPaidOn(booking) / booking.EstimatedCost);
    }

    private static DateTime StartOfWeek(DateTime day) =>
        day.AddDays(-(((int)day.DayOfWeek - (int)WeekStartsOn + 7) % 7));
}
