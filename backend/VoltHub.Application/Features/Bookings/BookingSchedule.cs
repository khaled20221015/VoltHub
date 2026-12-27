namespace VoltHub.Application.Features.Bookings;

using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public static class BookingSchedule
{
    public readonly record struct TimeWindow(int From, int To);

    public static int RoundUp(double minutes) =>
        (int)Math.Ceiling(minutes / BookingPolicy.SlotMinutes) * BookingPolicy.SlotMinutes;

    public static int RoundDown(double minutes) =>
        (int)Math.Floor(minutes / BookingPolicy.SlotMinutes) * BookingPolicy.SlotMinutes;

    public static TimeWindow? BookableRange(Charger charger, DateOnly date, DateTime now)
    {
        var today = DateOnly.FromDateTime(now);

        if (date < today || date > today.AddDays(BookingPolicy.MaxDaysAhead))
        {
            return null;
        }

        var from = RoundUp(charger.OpensAtMinutes);
        var to   = RoundDown(charger.ClosesAtMinutes);

        if (date == today)
        {
            from = Math.Max(from, RoundUp(now.TimeOfDay.TotalMinutes));
        }

        return to - from >= BookingPolicy.MinMinutes ? new TimeWindow(from, to) : null;
    }

    public static TimeWindow WindowOf(Booking booking, DateOnly date)
    {
        var midnight = date.ToDateTime(TimeOnly.MinValue);

        var from = Math.Clamp((booking.StartAt - midnight).TotalMinutes, 0, Charger.MinutesPerDay);
        var to   = Math.Clamp((booking.EndAt - midnight).TotalMinutes, 0, Charger.MinutesPerDay);

        return new TimeWindow(RoundDown(from), RoundUp(to));
    }

    public static IReadOnlyList<TimeWindow> FreeWindows(TimeWindow? bookable, IEnumerable<TimeWindow> taken)
    {
        if (bookable is not { } range)
        {
            return Array.Empty<TimeWindow>();
        }

        var free   = new List<TimeWindow>();
        var cursor = range.From;

        foreach (var window in taken.OrderBy(window => window.From))
        {
            if (window.From > cursor)
            {
                AddIfBookable(free, cursor, Math.Min(window.From, range.To));
            }

            cursor = Math.Max(cursor, window.To);
        }

        AddIfBookable(free, cursor, range.To);

        return free;
    }

    public static (BayNowStatus Status, int? BusyUntil) NowStatus(
        Charger charger, ChargingBay bay, IEnumerable<Booking> holding, DateTime now)
    {
        if (IsOutOfService(charger, bay))
        {
            return (BayNowStatus.Offline, null);
        }

        var minute = now.TimeOfDay.TotalMinutes;

        if (minute < charger.OpensAtMinutes || minute >= charger.ClosesAtMinutes)
        {
            return (BayNowStatus.Closed, null);
        }

        DateTime? freeAgainAt = null;
        var cursor = now;

        foreach (var booking in holding
                     .Where(booking => booking.ChargingBayId == bay.Id && booking.HoldsTheBay)
                     .OrderBy(booking => booking.StartAt))
        {
            if (booking.StartAt <= cursor && booking.EndAt > cursor)
            {
                freeAgainAt = booking.EndAt;
                cursor      = booking.EndAt;
            }
        }

        if (freeAgainAt is { } end)
        {
            return (BayNowStatus.InUse, (int)(end - now.Date).TotalMinutes);
        }

        return bay.Status == ChargerStatus.InUse
            ? (BayNowStatus.InUse, null)
            : (BayNowStatus.Available, null);
    }

    public static bool IsOutOfService(Charger charger, ChargingBay bay) =>
        charger.Status == ChargerStatus.Offline || bay.Status == ChargerStatus.Offline;

    private static void AddIfBookable(List<TimeWindow> free, int from, int to)
    {
        if (to - from >= BookingPolicy.MinMinutes)
        {
            free.Add(new TimeWindow(from, to));
        }
    }
}
