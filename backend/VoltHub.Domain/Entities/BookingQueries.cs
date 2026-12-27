namespace VoltHub.Domain.Entities;

using System.Linq.Expressions;
using VoltHub.Domain.Enums;

public static class BookingQueries
{
    public static Expression<Func<Booking, bool>> HoldsTheBay =>
        booking => booking.Status == BookingStatus.Confirmed;
    public static Expression<Func<Booking, bool>> RunningAt(DateTime now) =>
        booking => booking.Status == BookingStatus.Confirmed
                   && booking.StartAt <= now
                   && booking.EndAt > now;
}
