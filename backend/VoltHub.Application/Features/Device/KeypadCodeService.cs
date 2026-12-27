namespace VoltHub.Application.Features.Device;

using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Device.Dtos;

public class KeypadCodeService : IKeypadCodeService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IDeviceClient _device;
    private readonly IDateTimeProvider _clock;

    public KeypadCodeService(IUnitOfWork unitOfWork, IDeviceClient device, IDateTimeProvider clock)
    {
        _unitOfWork = unitOfWork;
        _device     = device;
        _clock      = clock;
    }

    public async Task<KeypadSyncResult?> SendCurrentCodesAsync(CancellationToken cancellationToken = default)
    {
        var leds = await _unitOfWork.Leds.GetAllAsync(cancellationToken);

        if (leds.Count == 0)
        {
            return null;
        }

        var now = _clock.LocalNow;

        var running = await _unitOfWork.Bookings.GetRunningForBaysAsync(
            leds.Select(led => led.ChargingBayId).ToList(), now, cancellationToken);

        var codes  = new Dictionary<string, string>();
        var states = new List<LedCodeState>();

        foreach (var led in leds)
        {
            var booking = running.FirstOrDefault(candidate =>
                candidate.ChargingBayId == led.ChargingBayId && candidate.AcceptsCodeAt(now));

            codes[led.Name] = booking?.AccessCode ?? string.Empty;

            states.Add(new LedCodeState(led.Name, led.Bay.Label, booking?.Id, booking?.EndAt));
        }

        var reply = await _device.SetCodesAsync(codes, cancellationToken);

        return new KeypadSyncResult(reply.Reachable, reply.StatusCode, states);
    }
}
