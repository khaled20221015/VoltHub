namespace VoltHub.Application.Features.Chargers.Dtos;

using System.ComponentModel.DataAnnotations;
using VoltHub.Domain.Enums;

public class CreateChargerRequest
{
    [Required, StringLength(120, MinimumLength = 3)]
    public string Name { get; set; } = string.Empty;

    [StringLength(250)]
    public string? Address { get; set; }

    [Required]
    public ChargerType Type { get; set; }

    [Range(-90, 90)]
    public double Latitude { get; set; }

    [Range(-180, 180)]
    public double Longitude { get; set; }

    [RegularExpression(@"^([01]\d|2[0-4]):[0-5]\d$", ErrorMessage = "Use HH:mm, like 06:45.")]
    public string? OpensAt { get; set; }

    [RegularExpression(@"^([01]\d|2[0-4]):[0-5]\d$", ErrorMessage = "Use HH:mm, like 22:45.")]
    public string? ClosesAt { get; set; }

    [Required, MinLength(1)]
    public List<CreateBayRequest> Bays { get; set; } = new();
}

public class CreateBayRequest
{
    [StringLength(40)]
    public string? Label { get; set; }

    [Required]
    public ChargingSpeed Speed { get; set; }

    [Range(0.01, 1000)]
    public decimal PricePerKWh { get; set; }

    [Range(0.1, 400)]
    public double PowerKw { get; set; }
}
