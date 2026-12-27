namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Application.Features.Ratings;
using VoltHub.Domain.Entities;

public interface IRatingRepository
{
    // What drivers wrote about one station, newest first.
    Task<IReadOnlyList<Rating>> GetLatestForStationAsync(int chargerId, int take, CancellationToken cancellationToken = default);

    // What station owners wrote about one driver, newest first.
    Task<IReadOnlyList<Rating>> GetLatestAboutDriverAsync(int driverId, int take, CancellationToken cancellationToken = default);

    // Average stars and count per station, for every id given that has at least one rating.
    Task<IReadOnlyDictionary<int, RatingScore>> GetStationScoresAsync(
        IReadOnlyCollection<int> chargerIds, CancellationToken cancellationToken = default);

    // Average stars and count per driver, for every id given that has at least one rating.
    Task<IReadOnlyDictionary<int, RatingScore>> GetDriverScoresAsync(
        IReadOnlyCollection<int> driverIds, CancellationToken cancellationToken = default);
}
