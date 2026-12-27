namespace VoltHub.Application.Features.Bookings.Dtos;

using VoltHub.Application.Features.Ratings.Dtos;
using VoltHub.Domain.Enums;

public class BookingDto
{
    public int Id { get; set; }

    public int ChargerId { get; set; }
    public string ChargerName { get; set; } = string.Empty;

    public int BayId { get; set; }
    public string BayLabel { get; set; } = string.Empty;
    public ChargingSpeed Speed { get; set; }
    public double PowerKw { get; set; }
    public decimal PricePerKWh { get; set; }

    public DateTime StartAt { get; set; }
    public DateTime EndAt { get; set; }
    public int DurationMinutes { get; set; }

    public double EstimatedEnergyKWh { get; set; }
    public decimal EstimatedCost { get; set; }
    public decimal BookingFee { get; set; }
    public decimal TotalCharged { get; set; }
    public string Currency { get; set; } = string.Empty;

    public string? AccessCode { get; set; }

    public BookingStatus Status { get; set; }

    public bool IsMetered { get; set; }

    public bool IsCharging { get; set; }

    public bool AwaitingDecision { get; set; }

    public int ChargedSeconds { get; set; }

    public bool BatteryFull { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public bool CanCancel { get; set; }

    public DateTime? CancelledAt { get; set; }
    public int UsedMinutes { get; set; }
    public decimal UsedCost { get; set; }
    public decimal RefundAmount { get; set; }

    public DateTime? SettledAt { get; set; }

    // True once the session is over, something really charged, and the driver has not rated it yet.
    public bool CanRate { get; set; }

    // The driver's own rating of the station for this booking, once given.
    public RatingDto? MyRating { get; set; }

    public decimal? WalletBalanceAfter { get; set; }
}
