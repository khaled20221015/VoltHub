namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;


///     Each lamp is named after the bay it stands for: Bay 1, Bay 2, Bay 3

public class Led : BaseEntity
{
    public string Name { get; set; } = string.Empty;
    public int ChargingBayId { get; set; }
    public ChargingBay Bay { get; set; } = null!;
}
