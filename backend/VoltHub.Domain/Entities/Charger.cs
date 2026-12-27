namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;
using VoltHub.Domain.Enums;


public abstract class Charger : AuditableEntity
{
    public const int MinutesPerDay = 24 * 60; // 1440 Minutes in the Day 
    public string Name { get; set; } = string.Empty;
    public string? Address { get; set; }

    public double Latitude { get; set; }
    public double Longitude { get; set; }

    public int OpensAtMinutes { get; set; } = 0;
    public int ClosesAtMinutes { get; set; } = MinutesPerDay;

    public bool IsOpenAllDay => OpensAtMinutes == 0 && ClosesAtMinutes == MinutesPerDay;

    public bool IsOpenBetween(int startMinutes, int endMinutes) =>
        startMinutes >= OpensAtMinutes && endMinutes <= ClosesAtMinutes;

    public ChargerStatus Status { get; set; } = ChargerStatus.Available;

   
    public ApprovalStatus Approval { get; set; } = ApprovalStatus.Pending;

    public int? ReviewedById { get; set; }
    public User? ReviewedBy { get; set; }

    public DateTime? ReviewedAt { get; set; }

    public ChargerType Type { get; set; }

    public int OwnerId { get; set; }
    public User Owner { get; set; } = null!;

    public ICollection<ChargingBay> Bays { get; set; } = new List<ChargingBay>();

    public ICollection<Booking> Bookings { get; set; } = new List<Booking>();
}
