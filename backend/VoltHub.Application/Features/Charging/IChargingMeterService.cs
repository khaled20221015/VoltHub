namespace VoltHub.Application.Features.Charging;

using VoltHub.Application.Features.Charging.Dtos;

public interface IChargingMeterService
{
    Task<MeterPassResult?> RunPassAsync(CancellationToken cancellationToken = default);
}
