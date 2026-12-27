namespace VoltHub.Application.Features.Ratings;

using VoltHub.Application.Features.Ratings.Dtos;
using VoltHub.Domain.Entities;

public static class RatingMappings
{
    public static RatingDto ToDto(this Rating rating) => new()
    {
        Id           = rating.Id,
        BookingId    = rating.BookingId,
        Target       = rating.Target,
        Stars        = rating.Stars,
        Comment      = rating.Comment,
        AuthorName   = FirstName(rating.Author),
        ChargerName  = rating.Booking?.Charger?.Name ?? string.Empty,
        CreatedAtUtc = DateTime.SpecifyKind(rating.CreatedAt, DateTimeKind.Utc)
    };

    public static RatingSummaryDto ToSummary(IReadOnlyList<Rating> latest, RatingScore? score) => new()
    {
        Average = score is null ? null : Math.Round(score.Average, 1, MidpointRounding.AwayFromZero),
        Count   = score?.Count ?? 0,
        Latest  = latest.Select(rating => rating.ToDto()).ToList()
    };

    // "Omar Haddad" -> "Omar". Only the first name goes out with a rating.
    public static string FirstName(User? user)
    {
        if (user is null)
        {
            return string.Empty;
        }

        var name = user.FullName.Trim();

        if (name.Length == 0)
        {
            return user.UserName;
        }

        var space = name.IndexOf(' ');

        return space > 0 ? name[..space] : name;
    }
}
