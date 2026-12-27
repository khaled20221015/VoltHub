namespace VoltHub.Application.Features.Bookings.Dtos;

using VoltHub.Domain.Enums;

public class AvailabilityDto
{
    public int ChargerId { get; set; }
    public string ChargerName { get; set; } = string.Empty;

    public string Date { get; set; } = string.Empty;

    public string OpensAt { get; set; } = string.Empty;
    public string ClosesAt { get; set; } = string.Empty;
    public bool IsOpenAllDay { get; set; }

    public DateTime ServerNow { get; set; }

    public int SlotMinutes { get; set; }
    public int MinMinutes { get; set; }
    public int MaxMinutes { get; set; }
    public int MaxDaysAhead { get; set; }

    public decimal BookingFee { get; set; }
    public string Currency { get; set; } = string.Empty;

    public List<BayAvailabilityDto> Bays { get; set; } = new();
}

public class BayAvailabilityDto
{
    public int BayId { get; set; }
    public string Label { get; set; } = string.Empty;
    public ChargingSpeed Speed { get; set; }
    public double PowerKw { get; set; }
    public decimal PricePerKWh { get; set; }

    public BayNowStatus NowStatus { get; set; }

    public string? BusyUntil { get; set; }

    public List<TimeWindowDto> Free { get; set; } = new();

    public List<BookedWindowDto> Booked { get; set; } = new();
}

public class TimeWindowDto
{
    public string From { get; set; } = string.Empty;
    public string To { get; set; } = string.Empty;
}

public class BookedWindowDto : TimeWindowDto
{
    public bool Mine { get; set; }
}
