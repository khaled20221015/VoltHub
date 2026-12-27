namespace VoltHub.Domain.Constants;

public static class ChargingPolicy
{
    public const int BatteryFullSeconds = 5 * 60;
    public const int MeterPollSeconds = 2; // The counter queries the board every two seconds.
}
