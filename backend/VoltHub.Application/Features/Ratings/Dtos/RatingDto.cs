namespace VoltHub.Application.Features.Ratings.Dtos;

using VoltHub.Domain.Enums;

public class RatingDto
{
    public int Id { get; set; }

    public int BookingId { get; set; }

    public RatingTarget Target { get; set; }

    public int Stars { get; set; }

    public string? Comment { get; set; }

    // First name only of whoever wrote it.
    public string AuthorName { get; set; } = string.Empty;

    // The station the session was at.
    public string ChargerName { get; set; } = string.Empty;

    public DateTime CreatedAtUtc { get; set; }
}
