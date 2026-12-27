namespace VoltHub.Application.Features.Chargers.Dtos;

using VoltHub.Domain.Enums;

public class ChargerBayDto
{
    public int Id { get; set; }

    public string Label { get; set; } = string.Empty;

    public ChargingSpeed Speed { get; set; }

    public decimal PricePerKWh { get; set; }

    public double PowerKw { get; set; }

    public ChargerStatus Status { get; set; }
}
