namespace VoltHubAPI.Services;

using VoltHub.Application.Features.Device;
using VoltHub.Application.Features.Device.Dtos;

public class KeypadCodeWorker : PeriodicWorker
{
    private readonly ILogger<KeypadCodeWorker> _logger;

    private KeypadSyncResult? _last;

    public KeypadCodeWorker(IServiceScopeFactory scopes, ILogger<KeypadCodeWorker> logger)
        : base(scopes, logger) => _logger = logger;

    protected override TimeSpan Interval => TimeSpan.FromSeconds(5);

    protected override string WhatItDoes => "Sending the keypad codes";

    protected override async Task RunPassAsync(IServiceProvider services, CancellationToken cancellationToken)
    {
        var sent = await services.GetRequiredService<IKeypadCodeService>().SendCurrentCodesAsync(cancellationToken);

        if (sent is null) return;

        LogChanges(_last, sent);
        _last = sent;
    }

    private void LogChanges(KeypadSyncResult? last, KeypadSyncResult now)
    {
        if (!now.Delivered && (last is null || last.Delivered || last.BoardStatusCode != now.BoardStatusCode))
        {
            if (now.BoardReachable)
            {
                _logger.LogWarning(
                    "The ESP32 board refused the keypad codes with status {Status}. Upload the sketch that has POST /codes.",
                    now.BoardStatusCode);
            }
            else
            {
                _logger.LogWarning("The ESP32 board did not answer. The keypad codes will be sent again when it is back.");
            }
        }
        else if (now.Delivered && last is not { Delivered: true })
        {
            _logger.LogInformation(
                "The ESP32 board took the keypad codes. They are sent again every {Seconds} seconds.",
                Interval.TotalSeconds);
        }

        foreach (var led in now.Leds)
        {
            var before = last?.Leds.FirstOrDefault(state => state.Led == led.Led);

            if (before?.BookingId == led.BookingId && (before is not null || led.BookingId is null))
            {
                continue;
            }

            if (led.BookingId is { } bookingId)
            {
                _logger.LogInformation(
                    "Keypad: the {Led} LED ({Bay}) now takes the code of booking {BookingId}, until {Until:HH:mm}.",
                    led.Led, led.BayLabel, bookingId, led.Until);
            }
            else
            {
                _logger.LogInformation(
                    "Keypad: booking {BookingId} on the {Led} LED ({Bay}) ended or was cancelled, so its code no longer works.",
                    before!.BookingId, led.Led, led.BayLabel);
            }
        }
    }
}
