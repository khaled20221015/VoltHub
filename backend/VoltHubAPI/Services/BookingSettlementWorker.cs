namespace VoltHubAPI.Services;

using VoltHub.Application.Features.Bookings;

public class BookingSettlementWorker : PeriodicWorker
{
    public BookingSettlementWorker(IServiceScopeFactory scopes, ILogger<BookingSettlementWorker> logger)
        : base(scopes, logger) { }

    protected override TimeSpan Interval => TimeSpan.FromSeconds(30);

    protected override string WhatItDoes => "Settling finished bookings";

    protected override Task RunPassAsync(IServiceProvider services, CancellationToken cancellationToken) =>
        services.GetRequiredService<IBookingService>().SettleFinishedAsync(cancellationToken);
}
