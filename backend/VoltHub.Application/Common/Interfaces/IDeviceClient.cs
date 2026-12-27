namespace VoltHub.Application.Common.Interfaces;

public interface IDeviceClient
{
    Task<DeviceReply> ChangeLedAsync(string led, bool on, CancellationToken cancellationToken = default);

    Task<DeviceReply> GetLedStatusAsync(string led, CancellationToken cancellationToken = default);

    Task<DeviceReply> GetAllStatusAsync(CancellationToken cancellationToken = default);

    Task<DeviceReply> GetNotificationsAsync(CancellationToken cancellationToken = default);

    Task<DeviceReply> SetCodesAsync(IReadOnlyDictionary<string, string> codes, CancellationToken cancellationToken = default);
}


public record DeviceReply(bool Reachable, int StatusCode, string Body);
