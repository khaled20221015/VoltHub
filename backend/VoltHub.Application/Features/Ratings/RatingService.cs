namespace VoltHub.Application.Features.Ratings;

using Microsoft.Extensions.Logging;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Ratings.Dtos;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

// Ratings after a charging session:
//   the EV Driver rates the station   (RateStationAsync)
//   the Station Owner rates the driver (RateDriverAsync)
// Both only once the session is over and something really charged: Booking.Rate
// refuses anything else, so the rule lives in one place (the Domain).
public class RatingService : IRatingService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICurrentUserService _currentUser;
    private readonly ILogger<RatingService> _logger;

    public RatingService(IUnitOfWork unitOfWork, ICurrentUserService currentUser, ILogger<RatingService> logger)
    {
        _unitOfWork  = unitOfWork;
        _currentUser = currentUser;
        _logger      = logger;
    }

    public async Task<RatingDto> RateStationAsync(
        int bookingId, RateRequest request, CancellationToken cancellationToken = default)
    {
        var driverId = _currentUser.RequireUserId();

        Validate(request);

        var booking = await _unitOfWork.Bookings.GetByIdAsync(bookingId, cancellationToken)
                      ?? throw new NotFoundException("Booking", bookingId);

        // Only the driver who made the booking can rate its station.
        if (booking.UserId != driverId)
        {
            throw new NotFoundException("Booking", bookingId);
        }

        if (booking.RatingOf(RatingTarget.Station) is not null)
        {
            throw new ConflictException("You have already rated this station for this session.");
        }

        var rating = booking.Rate(RatingTarget.Station, driverId, request.Stars, request.Comment);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "Driver {DriverId} rated {Charger} {Stars} star(s) for booking {BookingId}.",
            driverId, booking.Charger.Name, rating.Stars, booking.Id);

        rating.Author = await _unitOfWork.Users.GetByIdAsync(driverId, cancellationToken: cancellationToken) ?? rating.Author;

        return rating.ToDto();
    }

    public async Task<RatingDto> RateDriverAsync(
        int bookingId, RateRequest request, CancellationToken cancellationToken = default)
    {
        var ownerId = _currentUser.RequireUserId();

        Validate(request);

        var booking = await _unitOfWork.Bookings.GetByIdAsync(bookingId, cancellationToken)
                      ?? throw new NotFoundException("Booking", bookingId);

        // Only the owner of the station the session was at can rate its driver.
        if (booking.Charger.OwnerId != ownerId)
        {
            throw new NotFoundException("Booking", bookingId);
        }

        if (booking.RatingOf(RatingTarget.Driver) is not null)
        {
            throw new ConflictException("You have already rated the driver of this session.");
        }

        var rating = booking.Rate(RatingTarget.Driver, ownerId, request.Stars, request.Comment);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "Owner {OwnerId} rated driver {DriverId} {Stars} star(s) for booking {BookingId} at {Charger}.",
            ownerId, booking.UserId, rating.Stars, booking.Id, booking.Charger.Name);

        rating.Author = await _unitOfWork.Users.GetByIdAsync(ownerId, cancellationToken: cancellationToken) ?? rating.Author;

        return rating.ToDto();
    }

    public async Task<RatingSummaryDto> GetForStationAsync(int chargerId, CancellationToken cancellationToken = default)
    {
        _ = await _unitOfWork.Chargers.GetByIdAsync(chargerId, cancellationToken)
            ?? throw new NotFoundException("Charger", chargerId);

        var latest = await _unitOfWork.Ratings.GetLatestForStationAsync(chargerId, RatingPolicy.LatestShown, cancellationToken);
        var scores = await _unitOfWork.Ratings.GetStationScoresAsync(new[] { chargerId }, cancellationToken);

        return RatingMappings.ToSummary(latest, scores.GetValueOrDefault(chargerId));
    }

    public async Task<RatingSummaryDto> GetAboutMeAsync(CancellationToken cancellationToken = default)
    {
        var driverId = _currentUser.RequireUserId();

        var latest = await _unitOfWork.Ratings.GetLatestAboutDriverAsync(driverId, RatingPolicy.LatestShown, cancellationToken);
        var scores = await _unitOfWork.Ratings.GetDriverScoresAsync(new[] { driverId }, cancellationToken);

        return RatingMappings.ToSummary(latest, scores.GetValueOrDefault(driverId));
    }

    public async Task<IReadOnlyList<OwnerSessionDto>> GetOwnerSessionsAsync(CancellationToken cancellationToken = default)
    {
        var ownerId = _currentUser.RequireUserId();

        var sessions = await _unitOfWork.Bookings.GetFinishedForOwnerAsync(
            ownerId, RatingPolicy.OwnerSessionsShown, cancellationToken);

        var driverIds = sessions.Select(booking => booking.UserId).Distinct().ToList();
        var scores    = await _unitOfWork.Ratings.GetDriverScoresAsync(driverIds, cancellationToken);

        return sessions
            .Select(booking =>
            {
                var score    = scores.GetValueOrDefault(booking.UserId);
                var myRating = booking.RatingOf(RatingTarget.Driver);

                return new OwnerSessionDto
                {
                    BookingId   = booking.Id,
                    ChargerId   = booking.ChargerId,
                    ChargerName = booking.Charger?.Name ?? string.Empty,
                    BayLabel    = booking.Bay?.Label ?? string.Empty,
                    StartAt     = booking.StartAt,
                    EndAt       = booking.EndAt,
                    UsedMinutes = booking.UsedMinutes,
                    Earned      = booking.OwnerPayout,
                    Currency    = BookingPolicy.Currency,

                    DriverId          = booking.UserId,
                    DriverName        = booking.User?.FullName ?? string.Empty,
                    DriverAverage     = score is null ? null : Math.Round(score.Average, 1, MidpointRounding.AwayFromZero),
                    DriverRatingCount = score?.Count ?? 0,

                    CanRate  = booking.CanBeRated && myRating is null,
                    MyRating = myRating?.ToDto()
                };
            })
            .ToList();
    }

    private static void Validate(RateRequest request)
    {
        var errors = new Dictionary<string, string[]>();

        if (request.Stars < RatingPolicy.MinStars || request.Stars > RatingPolicy.MaxStars)
        {
            errors[nameof(RateRequest.Stars)] = new[]
            {
                $"Pick from {RatingPolicy.MinStars} to {RatingPolicy.MaxStars} stars."
            };
        }

        if (request.Comment is { } comment && comment.Trim().Length > RatingPolicy.CommentMaxLength)
        {
            errors[nameof(RateRequest.Comment)] = new[]
            {
                $"Keep the comment under {RatingPolicy.CommentMaxLength} characters."
            };
        }

        if (errors.Count > 0)
        {
            throw new AppValidationException(errors);
        }
    }
}
