namespace VoltHub.Application.Features.Chargers.Dtos;

using VoltHub.Domain.Enums;

public class ChargerDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Address { get; set; }

    public double Latitude { get; set; }
    public double Longitude { get; set; }

    public ChargerType Type { get; set; }

    public ChargerStatus Status { get; set; }

    public string OpensAt { get; set; } = string.Empty;
    public string ClosesAt { get; set; } = string.Empty;
    public bool IsOpenAllDay { get; set; }

    public ApprovalStatus Approval { get; set; }

    public DateTime SubmittedAt { get; set; }

    public List<ChargerBayDto> Bays { get; set; } = new();

    public string OwnerName { get; set; } = string.Empty;

    public double? DistanceKm { get; set; }
}
