namespace VoltHub.Application.Features.Owners.Dtos;

using VoltHub.Domain.Enums;

public class OwnerStatusDto
{
    public DateTime ServerNow { get; set; }

    public int ApprovedPlaces { get; set; }

    public int DashboardMinPlaces { get; set; }

    public bool DashboardUnlocked { get; set; }

    public List<OwnerPlaceDto> Places { get; set; } = new();
}

public class OwnerPlaceDto
{
    public int ChargerId { get; set; }
    public string Name { get; set; } = string.Empty;
    public ChargerType Type { get; set; }
    public string? Address { get; set; }

    public ApprovalStatus Approval { get; set; }

    public string OpensAt { get; set; } = string.Empty;
    public string ClosesAt { get; set; } = string.Empty;

    public List<OwnerBayDto> Bays { get; set; } = new();

    public int BookingsToday { get; set; }

    public NextBookingDto? NextBooking { get; set; }

    // What drivers rated this place: null while nobody has.
    public double? AverageStars { get; set; }

    public int RatingCount { get; set; }
}

public class OwnerBayDto
{
    public int BayId { get; set; }
    public string Label { get; set; } = string.Empty;
    public ChargingSpeed Speed { get; set; }
    public double PowerKw { get; set; }
    public decimal PricePerKWh { get; set; }

    public BayNowStatus? NowStatus { get; set; }

    public string? BusyUntil { get; set; }
}

public class NextBookingDto
{
    public string BayLabel { get; set; } = string.Empty;
    public string From { get; set; } = string.Empty;
    public string To { get; set; } = string.Empty;
}
