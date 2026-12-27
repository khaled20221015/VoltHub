namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Ratings;
using VoltHub.Application.Features.Ratings.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// Ratings after a charging session: the EV Driver rates the station, the Station Owner
/// rates the driver. Stars from 1 to 5 plus an optional comment, once per side per session.
/// </summary>
/// <remarks>
/// A session can be rated only once it is <b>over</b> and something <b>really charged</b>
/// (at least one billed minute). A booking cancelled before it started, or one nobody
/// ever plugged into, can never be rated.
/// </remarks>
[ApiController]
[Route("api")]
[Produces("application/json")]
public class RatingsController : ControllerBase
{
    private readonly IRatingService _ratings;

    public RatingsController(IRatingService ratings) => _ratings = ratings;

    /// <summary>
    /// What drivers said about one charging place. No token needed.
    /// </summary>
    /// <remarks>
    /// <b>average</b> is null while nobody has rated it. <b>latest</b> holds the newest
    /// ratings first, each with the driver's first name only.
    /// </remarks>
    [AllowAnonymous]
    [HttpGet("chargers/{chargerId:int}/ratings")]
    [ProducesResponseType(typeof(ApiResponse<RatingSummaryDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<RatingSummaryDto>>> GetForStation(
        int chargerId, CancellationToken cancellationToken)
    {
        var summary = await _ratings.GetForStationAsync(chargerId, cancellationToken);

        return Ok(ApiResponse<RatingSummaryDto>.Ok(summary));
    }

    /// <summary>
    /// EV Driver: rates the station of one of your finished bookings.
    /// </summary>
    /// <remarks>
    /// <b>400</b> while the session is still going, when nothing was charged, or for stars
    /// outside 1 to 5. <b>409</b> if you already rated this booking. <b>404</b> for a booking
    /// that is not yours.
    /// </remarks>
    [HasPermission(Permissions.Bookings.View)]
    [HttpPost("bookings/{bookingId:int}/rating")]
    [ProducesResponseType(typeof(ApiResponse<RatingDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse<RatingDto>>> RateStation(
        int bookingId, RateRequest request, CancellationToken cancellationToken)
    {
        var rating = await _ratings.RateStationAsync(bookingId, request, cancellationToken);

        return Ok(ApiResponse<RatingDto>.Ok(rating, "Thanks! Your rating was saved."));
    }

    /// <summary>
    /// EV Driver: what station owners said about you.
    /// </summary>
    [HasPermission(Permissions.Bookings.View)]
    [HttpGet("driver/ratings")]
    [ProducesResponseType(typeof(ApiResponse<RatingSummaryDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<RatingSummaryDto>>> GetAboutMe(CancellationToken cancellationToken)
    {
        var summary = await _ratings.GetAboutMeAsync(cancellationToken);

        return Ok(ApiResponse<RatingSummaryDto>.Ok(summary));
    }

    /// <summary>
    /// Station Owner: finished charging sessions at your places, newest first.
    /// </summary>
    /// <remarks>
    /// Only sessions that are over and really charged are listed, at most 50. Each one
    /// carries the driver, what other owners rated that driver so far, and your own rating
    /// once you gave it. <b>canRate</b> is true while you still can.
    /// </remarks>
    [HasPermission(Permissions.Chargers.View)]
    [HttpGet("owner/sessions")]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<OwnerSessionDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<OwnerSessionDto>>>> GetOwnerSessions(
        CancellationToken cancellationToken)
    {
        var sessions = await _ratings.GetOwnerSessionsAsync(cancellationToken);

        return Ok(ApiResponse<IReadOnlyList<OwnerSessionDto>>.Ok(sessions));
    }

    /// <summary>
    /// Station Owner: rates the driver of a finished session at one of your places.
    /// </summary>
    /// <remarks>
    /// Same rules as the driver's side: <b>400</b> before the session is over or when
    /// nothing charged, <b>409</b> if you already rated it, <b>404</b> when the session was
    /// not at one of your places.
    /// </remarks>
    [HasPermission(Permissions.Chargers.View)]
    [HttpPost("owner/sessions/{bookingId:int}/rating")]
    [ProducesResponseType(typeof(ApiResponse<RatingDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse<RatingDto>>> RateDriver(
        int bookingId, RateRequest request, CancellationToken cancellationToken)
    {
        var rating = await _ratings.RateDriverAsync(bookingId, request, cancellationToken);

        return Ok(ApiResponse<RatingDto>.Ok(rating, "Thanks! Your rating of the driver was saved."));
    }
}
