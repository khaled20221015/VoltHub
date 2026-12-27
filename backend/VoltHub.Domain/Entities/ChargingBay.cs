namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Enums;


public class ChargingBay : AuditableEntity
{
    public int ChargerId { get; set; }
    public Charger Charger { get; set; } = null!;

    public string Label { get; set; } = string.Empty;

    public ChargingSpeed Speed { get; set; }

    public decimal PricePerKWh { get; set; }

    public double PowerKw { get; set; }

    public ChargerStatus Status { get; set; } = ChargerStatus.Available;

    public ICollection<Booking> Bookings { get; set; } = new List<Booking>();

    public Led? Led { get; set; }

    //   Energy (kWh) = Power (kW) × Time (hours)
    //   Cost         = Energy (kWh) × Price per kWh
    //   total  = cost + BookingPolicy.Fee 

    public BookingQuote Quote(int minutes)
    {
        if (minutes <= 0) throw new ArgumentOutOfRangeException(nameof(minutes));
        var hours = minutes / 60.0;
        var energy = Math.Round(PowerKw * hours, 3, MidpointRounding.AwayFromZero);
        var cost   = Math.Round(PricePerKWh * (decimal)energy, 2, MidpointRounding.AwayFromZero);
        return new BookingQuote(energy, cost, BookingPolicy.Fee, cost + BookingPolicy.Fee);
    }
}
public readonly record struct BookingQuote(
    double EnergyKWh,
    decimal EstimatedCost,
    decimal BookingFee,
    decimal Total);
