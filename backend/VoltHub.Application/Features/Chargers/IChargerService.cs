namespace VoltHub.Application.Features.Chargers;

using VoltHub.Application.Features.Chargers.Dtos;

public interface IChargerService
{
    Task<IReadOnlyList<ChargerDto>> GetAsync(ChargerFilter filter, CancellationToken cancellationToken = default);

    Task<ChargerDto> GetByIdAsync(int id, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<ChargerDto>> GetMineAsync(CancellationToken cancellationToken = default);

    Task<ChargerDto> CreateAsync(CreateChargerRequest request, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<ChargerDto>> GetAwaitingReviewAsync(CancellationToken cancellationToken = default);

    Task<ChargerDto> ReviewAsync(int id, ReviewChargerRequest request, CancellationToken cancellationToken = default);
}
