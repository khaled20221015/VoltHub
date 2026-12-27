namespace VoltHub.Application.Features.Charging.Dtos;

public record MeterPassResult(bool BoardOnline, IReadOnlyList<MeterChange> Changes);

public record MeterChange(string Led, string BayLabel, int BookingId, MeterEvent What, int ChargedSeconds);

public enum MeterEvent
{
    Started,

    Paused,

    Unplugged,

    BatteryFull
}
