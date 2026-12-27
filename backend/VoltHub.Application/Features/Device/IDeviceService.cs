namespace VoltHub.Application.Features.Device;

using VoltHub.Application.Features.Device.Dtos;

public interface IDeviceService
{
    Task<IReadOnlyList<LedDto>> GetLedsAsync(CancellationToken cancellationToken = default);

    Task<DeviceReplyDto> ChangeLedAsync(ChangeLedRequest request, CancellationToken cancellationToken = default);

    Task<DeviceReplyDto> GetLedStatusAsync(string led, CancellationToken cancellationToken = default);

    Task<DeviceReplyDto> GetAllStatusAsync(CancellationToken cancellationToken = default);

    Task<ChargingNotificationsDto> GetNotificationsAsync(CancellationToken cancellationToken = default);
}
