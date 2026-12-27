namespace VoltHub.Application.Features.Charging;

using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Charging.Dtos;
using VoltHub.Application.Features.Device;
using VoltHub.Domain.Entities;

public class ChargingMeterService : IChargingMeterService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IDeviceService _device;
    private readonly IChargingService _charging;
    private readonly IDateTimeProvider _clock;
    private readonly ChargingBoardState _board;

    public ChargingMeterService(
        IUnitOfWork unitOfWork,
        IDeviceService device,
        IChargingService charging,
        IDateTimeProvider clock,
        ChargingBoardState board)
    {
        _unitOfWork = unitOfWork;
        _device     = device;
        _charging   = charging;
        _clock      = clock;
        _board      = board;
    }

    public async Task<MeterPassResult?> RunPassAsync(CancellationToken cancellationToken = default)
    {
        var leds = await _unitOfWork.Leds.GetAllAsync(cancellationToken);

        if (leds.Count == 0)
        {
            return null;
        }

        var reply = await _device.GetNotificationsAsync(cancellationToken);

        _board.Record(reply.Online);

        var sensed = reply.Notifications.ToDictionary(
            note => note.Led,
            note => note,
            StringComparer.OrdinalIgnoreCase);

        var now = _clock.LocalNow;

        var running = await _unitOfWork.Bookings.GetRunningForBaysAsync(
            leds.Select(led => led.ChargingBayId).ToList(), now, cancellationToken);

        var changes = new List<MeterChange>();

        var filled = new List<(Led Led, Booking Booking)>();

        foreach (var led in leds)
        {
            var booking = running.FirstOrDefault(candidate => candidate.ChargingBayId == led.ChargingBayId);

            if (booking is null) continue;

            sensed.TryGetValue(led.Name, out var note);

            var charging = reply.Online && note is { ChargingState: true };

            var cablePulled = reply.Online && note is { On: true } && booking.HasEverCharged;

            var wasCharging = booking.IsCharging;
            var wasAsking   = booking.DisconnectedAt is not null;

            if (charging)
            {
                booking.ChargingStarted(now);
            }
            else
            {
                booking.ChargingStopped(now, cablePulled);
            }

            if (booking.BatteryIsFullAt(now) && now < booking.EndAt)
            {
                filled.Add((led, booking));
                continue;
            }

            var asking = booking.DisconnectedAt is not null;

            if (booking.IsCharging == wasCharging && asking == wasAsking) continue;

            var what = booking.IsCharging ? MeterEvent.Started
                     : asking             ? MeterEvent.Unplugged
                     :                      MeterEvent.Paused;

            changes.Add(new MeterChange(
                led.Name, led.Bay.Label, booking.Id, what, booking.ChargedSecondsAt(now)));
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        foreach (var (led, booking) in filled)
        {
            await _charging.StopAsync(booking, now, batteryFull: true, cancellationToken);

            changes.Add(new MeterChange(
                led.Name, led.Bay.Label, booking.Id, MeterEvent.BatteryFull, booking.ChargedSeconds));
        }

        return new MeterPassResult(reply.Online, changes);
    }
}
