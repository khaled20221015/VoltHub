namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Domain.Entities;

public interface ILedRepository
{
    Task<IReadOnlyList<Led>> GetAllAsync(CancellationToken cancellationToken = default);

    Task<Led?> GetByNameAsync(string name, CancellationToken cancellationToken = default);
}
