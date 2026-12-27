namespace VoltHub.Application.Features.Ratings.Dtos;

// A station's ratings (for the station page) or a driver's (for their profile).
public class RatingSummaryDto
{
    // Null while nobody has rated yet. Rounded to one decimal, e.g. 4.3
    public double? Average { get; set; }

    public int Count { get; set; }

    // The newest ratings, newest first.
    public List<RatingDto> Latest { get; set; } = new();
}
