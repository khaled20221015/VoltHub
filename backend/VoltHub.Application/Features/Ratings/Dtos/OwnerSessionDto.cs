namespace VoltHub.Application.Features.Ratings.Dtos;

// One finished charging session at one of the owner's places, for the "Rate drivers" page.
public class OwnerSessionDto
{
    public int BookingId { get; set; }

    public int ChargerId { get; set; }
    public string ChargerName { get; set; } = string.Empty;
    public string BayLabel { get; set; } = string.Empty;

    public DateTime StartAt { get; set; }
    public DateTime EndAt { get; set; }

    public int UsedMinutes { get; set; }

    // What this session paid into the owner's wallet.
    public decimal Earned { get; set; }
    public string Currency { get; set; } = string.Empty;

    public int DriverId { get; set; }
    public string DriverName { get; set; } = string.Empty;

    // What other owners have said about this driver so far.
    public double? DriverAverage { get; set; }
    public int DriverRatingCount { get; set; }

    public bool CanRate { get; set; }

    // The owner's own rating of the driver for this session, once given.
    public RatingDto? MyRating { get; set; }
}
