namespace VoltHub.Application.Features.Chargers.Dtos;

using VoltHub.Domain.Enums;

public class ChargerFilter
{
    public ChargerType? Type { get; set; }

    public ApprovalStatus? Approval { get; set; }

    public string? Search { get; set; }

    public double? Latitude { get; set; }
    public double? Longitude { get; set; }

    public double? RadiusKm { get; set; }
}
