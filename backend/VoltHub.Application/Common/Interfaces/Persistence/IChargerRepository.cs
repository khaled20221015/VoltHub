namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Application.Features.Chargers.Dtos;
using VoltHub.Domain.Entities;

public interface IChargerRepository
{
    Task<IReadOnlyList<Charger>> GetAsync(ChargerFilter filter, CancellationToken cancellationToken = default);

    Task<Charger?> GetByIdAsync(int id, CancellationToken cancellationToken = default);

    Task<ChargingBay?> GetBayByIdAsync(int bayId, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Charger>> GetAwaitingReviewAsync(CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Charger>> GetByOwnerAsync(int ownerId, CancellationToken cancellationToken = default);

    Task AddAsync(Charger charger, CancellationToken cancellationToken = default);

    void Update(Charger charger);
}
