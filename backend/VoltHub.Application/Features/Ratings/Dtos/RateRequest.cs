namespace VoltHub.Application.Features.Ratings.Dtos;

// What the app sends to rate a finished session: 1 to 5 stars and an optional comment.
public class RateRequest
{
    public int Stars { get; set; }

    public string? Comment { get; set; }
}
