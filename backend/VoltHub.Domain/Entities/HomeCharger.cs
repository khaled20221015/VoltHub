namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Enums;

public class HomeCharger : Charger
{
    public HomeCharger() => Type = ChargerType.Home;
}
