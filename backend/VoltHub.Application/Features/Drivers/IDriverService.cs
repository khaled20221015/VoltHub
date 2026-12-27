namespace VoltHub.Application.Features.Drivers;

using VoltHub.Application.Features.Drivers.Dtos;

public interface IDriverService
{
    Task<DriverSpendingDto> GetSpendingAsync(CancellationToken cancellationToken = default);
}
