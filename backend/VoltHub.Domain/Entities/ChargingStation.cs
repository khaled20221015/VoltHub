namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Enums;

public class ChargingStation : Charger
{
    public ChargingStation() => Type = ChargerType.Station;
}
