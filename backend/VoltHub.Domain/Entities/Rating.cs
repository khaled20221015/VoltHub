namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;
using VoltHub.Domain.Enums;

// One rating written after a charging session is over.
// A booking can carry two of them at most: one by the driver about the station
// (Target = Station) and one by the station owner about the driver (Target = Driver).
public class Rating : AuditableEntity
{
    public int BookingId { get; set; }
    public Booking Booking { get; set; } = null!;

    public RatingTarget Target { get; set; }

    // The person who wrote it: the driver for a Station rating, the owner for a Driver rating.
    public int AuthorId { get; set; }
    public User Author { get; set; } = null!;

    // 1 to 5
    public int Stars { get; set; }

    // Optional text, e.g. "Left the cable on the floor again".
    public string? Comment { get; set; }
}
