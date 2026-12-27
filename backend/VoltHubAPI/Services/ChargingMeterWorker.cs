namespace VoltHubAPI.Services;

using VoltHub.Application.Features.Charging;
using VoltHub.Application.Features.Charging.Dtos;
using VoltHub.Domain.Constants;

public class ChargingMeterWorker : PeriodicWorker
{
    private readonly ILogger<ChargingMeterWorker> _logger;

    private bool? _boardOnline;

    public ChargingMeterWorker(IServiceScopeFactory scopes, ILogger<ChargingMeterWorker> logger)
        : base(scopes, logger) => _logger = logger;

    protected override TimeSpan Interval => TimeSpan.FromSeconds(ChargingPolicy.MeterPollSeconds);

    protected override string WhatItDoes => "Reading the charging meter";

    protected override async Task RunPassAsync(IServiceProvider services, CancellationToken cancellationToken)
    {
        var pass = await services.GetRequiredService<IChargingMeterService>().RunPassAsync(cancellationToken);

        if (pass is not null) Report(pass);
    }

    private void Report(MeterPassResult pass)
    {
        if (_boardOnline != pass.BoardOnline)
        {
            if (pass.BoardOnline)
            {
                _logger.LogInformation(
                    "The charging meter is reading the board every {Seconds} second(s).", Interval.TotalSeconds);
            }
            else
            {
                _logger.LogWarning(
                    "The ESP32 board is not answering, so the charging meters are paused. " +
                    "Nobody is charged for this time.");
            }

            _boardOnline = pass.BoardOnline;
        }

        foreach (var change in pass.Changes)
        {
            var minutes = change.ChargedSeconds / 60;
            var seconds = change.ChargedSeconds % 60;

            switch (change.What)
            {
                case MeterEvent.Started:
                    _logger.LogInformation(
                        "Meter: booking {BookingId} on the {Led} lamp ({Bay}) is charging.",
                        change.BookingId, change.Led, change.BayLabel);
                    break;

                case MeterEvent.BatteryFull:
                    _logger.LogInformation(
                        "Meter: the battery on the {Led} lamp ({Bay}) is full after {Minutes}m {Seconds}s. " +
                        "Booking {BookingId} has been closed and the lamp switched off.",
                        change.Led, change.BayLabel, minutes, seconds, change.BookingId);
                    break;

                case MeterEvent.Unplugged:
                    _logger.LogWarning(
                        "Meter: the charger was unplugged on the {Led} lamp ({Bay}). Booking {BookingId} is paused " +
                        "at {Minutes}m {Seconds}s and the driver is being asked whether to carry on.",
                        change.Led, change.BayLabel, change.BookingId, minutes, seconds);
                    break;

                default:
                    _logger.LogInformation(
                        "Meter: booking {BookingId} on the {Led} lamp ({Bay}) stopped charging at {Minutes}m {Seconds}s.",
                        change.BookingId, change.Led, change.BayLabel, minutes, seconds);
                    break;
            }
        }
    }
}
