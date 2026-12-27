namespace VoltHub.Application.Features.Owners;

using VoltHub.Application.Features.Owners.Dtos;

public interface IOwnerService
{
    Task<OwnerStatusDto> GetStatusAsync(CancellationToken cancellationToken = default);

    Task<OwnerDashboardDto> GetDashboardAsync(CancellationToken cancellationToken = default);
}
