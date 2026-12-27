namespace VoltHub.Application.Features.Ratings;

using VoltHub.Application.Features.Ratings.Dtos;

public interface IRatingService
{
    // EV Driver: rate the station of one of my finished bookings.
    Task<RatingDto> RateStationAsync(int bookingId, RateRequest request, CancellationToken cancellationToken = default);

    // Station Owner: rate the driver of a finished session at one of my places.
    Task<RatingDto> RateDriverAsync(int bookingId, RateRequest request, CancellationToken cancellationToken = default);

    // Anyone: what drivers said about a station.
    Task<RatingSummaryDto> GetForStationAsync(int chargerId, CancellationToken cancellationToken = default);

    // EV Driver: what station owners said about me.
    Task<RatingSummaryDto> GetAboutMeAsync(CancellationToken cancellationToken = default);

    // Station Owner: finished sessions at my places, to rate their drivers.
    Task<IReadOnlyList<OwnerSessionDto>> GetOwnerSessionsAsync(CancellationToken cancellationToken = default);
}
