namespace VoltHub.Application.Features.Charging.Dtos;

using VoltHub.Application.Features.Ratings.Dtos;

public class ChargingSessionDto
{
    public int BookingId { get; set; }

    public string ChargerName { get; set; } = string.Empty;
    public string BayLabel { get; set; } = string.Empty;

    public string? Led { get; set; }

    public double PowerKw { get; set; }
    public decimal PricePerKWh { get; set; }
    public string Currency { get; set; } = string.Empty;

    public DateTime StartAt { get; set; }
    public DateTime EndAt { get; set; }

    public DateTime ServerNow { get; set; }

    public string Status { get; set; } = string.Empty;

    public bool IsLive { get; set; }

    public bool IsRunning { get; set; }

    public bool IsMetered { get; set; }

    public bool IsCharging { get; set; }

    public int ChargedSeconds { get; set; }

    public double EnergyKWh { get; set; }

    public decimal Spent { get; set; }

    public int BillableMinutes { get; set; }

    public int DurationMinutes { get; set; }
    public double EstimatedEnergyKWh { get; set; }
    public decimal EstimatedCost { get; set; }
    public decimal BookingFee { get; set; }
    public decimal TotalCharged { get; set; }

    public decimal RefundIfEndedNow { get; set; }

    public bool AwaitingDecision { get; set; }

    public DateTime? DisconnectedAt { get; set; }

    public string Message { get; set; } = string.Empty;

    public int BatteryPercent { get; set; }

    public int BatteryFullSeconds { get; set; }

    public bool BoardOnline { get; set; }

    public DateTime? EndedAt { get; set; }

    public bool BatteryFull { get; set; }

    public DateTime? CancelledAt { get; set; }

    public int UsedMinutes { get; set; }
    public decimal UsedCost { get; set; }
    public decimal RefundAmount { get; set; }

    public DateTime? SettledAt { get; set; }

    // The receipt offers "Rate this station" while this is true.
    public bool CanRate { get; set; }

    public RatingDto? MyRating { get; set; }

    public decimal? WalletBalanceAfter { get; set; }
}
