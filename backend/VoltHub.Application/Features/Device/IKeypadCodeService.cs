namespace VoltHub.Application.Features.Device;

using VoltHub.Application.Features.Device.Dtos;

public interface IKeypadCodeService
{
    Task<KeypadSyncResult?> SendCurrentCodesAsync(CancellationToken cancellationToken = default);
}
