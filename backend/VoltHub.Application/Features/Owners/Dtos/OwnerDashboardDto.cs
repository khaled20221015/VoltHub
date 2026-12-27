namespace VoltHub.Application.Features.Owners.Dtos;

using VoltHub.Domain.Enums;

public class OwnerDashboardDto
{
    public string From { get; set; } = string.Empty;
    public string To { get; set; } = string.Empty;

    public string Currency { get; set; } = string.Empty;

    public decimal TotalEarnings { get; set; }

    public int TotalBookings { get; set; }

    public List<PlaceEarningsDto> Places { get; set; } = new();

    public List<double> BusyHours { get; set; } = new();

    public int TotalBays { get; set; }
}

public class PlaceEarningsDto
{
    public int ChargerId { get; set; }
    public string Name { get; set; } = string.Empty;
    public ChargerType Type { get; set; }

    public decimal Earnings { get; set; }

    public int Bookings { get; set; }
}
