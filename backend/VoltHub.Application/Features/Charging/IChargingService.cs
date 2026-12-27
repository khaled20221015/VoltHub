namespace VoltHub.Application.Features.Charging;

using VoltHub.Application.Features.Charging.Dtos;
using VoltHub.Domain.Entities;

public interface IChargingService
{
    Task<ChargingSessionDto> GetAsync(int bookingId, CancellationToken cancellationToken = default);

    Task<ChargingSessionDto> ContinueAsync(int bookingId, CancellationToken cancellationToken = default);

    Task<ChargingSessionDto> EndAsync(int bookingId, CancellationToken cancellationToken = default);

    Task StopAsync(Booking booking, DateTime now, bool batteryFull, CancellationToken cancellationToken = default);
}
