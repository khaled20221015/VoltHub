namespace VoltHub.Application.Features.Device.Dtos;

public record KeypadSyncResult(bool BoardReachable, int BoardStatusCode, IReadOnlyList<LedCodeState> Leds)
{
    public bool Delivered => BoardReachable && BoardStatusCode is >= 200 and < 300;
}

public record LedCodeState(string Led, string BayLabel, int? BookingId, DateTime? Until);
