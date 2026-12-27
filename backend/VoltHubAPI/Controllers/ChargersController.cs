namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Chargers;
using VoltHub.Application.Features.Chargers.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// Charging places: the public map, registering a new one, and the administrator's
/// approval queue. A place is either a station with several bays or a home charger
/// with one.
/// </summary>
[ApiController]
[Route("api/chargers")]
[Produces("application/json")]
public class ChargersController : ControllerBase
{
    private readonly IChargerService _chargers;

    public ChargersController(IChargerService chargers) => _chargers = chargers;

    /// <summary>
    /// Every approved charging place, for the map. No token needed.
    /// </summary>
    /// <remarks>
    /// Open to anyone, so the map works before a visitor signs in.
    /// <br/>
    /// Send <b>latitude</b> and <b>longitude</b> to get them nearest first with the distance
    /// filled in, and <b>radiusKm</b> to keep only what is close. Places still waiting for
    /// approval, or turned down, never appear here.
    /// </remarks>
    [AllowAnonymous]
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<ChargerDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<ChargerDto>>>> GetAll(
        [FromQuery] ChargerFilter filter,
        CancellationToken cancellationToken)
    {
        var chargers = await _chargers.GetAsync(filter, cancellationToken);

        return Ok(ApiResponse<IReadOnlyList<ChargerDto>>.Ok(chargers));
    }

    /// <summary>
    /// One charging place with all of its bays. No token needed.
    /// </summary>
    /// <remarks>
    /// Each bay carries its own speed, power in kW and price per kWh, which is how a single
    /// station can sell slow and fast charging at different prices.
    /// </remarks>
    [AllowAnonymous]
    [HttpGet("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse<ChargerDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<ChargerDto>>> GetById(
        int id,
        CancellationToken cancellationToken)
    {
        var charger = await _chargers.GetByIdAsync(id, cancellationToken);

        return Ok(ApiResponse<ChargerDto>.Ok(charger));
    }

    /// <summary>
    /// Every place you registered, whatever its approval state.
    /// </summary>
    /// <remarks>
    /// For the Station Owner's own screens. Unlike the public map, this includes places
    /// still waiting for review and ones that were turned down.
    /// </remarks>
    [HasPermission(Permissions.Chargers.View)]
    [HttpGet("mine")]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<ChargerDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<ChargerDto>>>> GetMine(
        CancellationToken cancellationToken)
    {
        var chargers = await _chargers.GetMineAsync(cancellationToken);

        return Ok(ApiResponse<IReadOnlyList<ChargerDto>>.Ok(chargers));
    }

    /// <summary>
    /// Places waiting for an administrator to review them.
    /// </summary>
    /// <remarks>
    /// A newly registered place stays invisible on the map until it is approved here.
    /// </remarks>
    [HasPermission(Permissions.Chargers.Approve)]
    [HttpGet("pending")]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<ChargerDto>>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<ChargerDto>>>> GetPending(
        CancellationToken cancellationToken)
    {
        var waiting = await _chargers.GetAwaitingReviewAsync(cancellationToken);

        return Ok(ApiResponse<IReadOnlyList<ChargerDto>>.Ok(waiting));
    }

    /// <summary>
    /// Approves a place or turns it down.
    /// </summary>
    /// <remarks>
    /// Send <b>approve: true</b> to put it on the map, or <b>false</b> to turn it down. There
    /// is no reason field on purpose - the decision is yes or no.
    /// <br/>
    /// The service checks the caller really is an administrator, not just that they hold
    /// the permission, so a Station Owner can never wave their own submission through.
    /// </remarks>
    [HasPermission(Permissions.Chargers.Approve)]
    [HttpPost("{id:int}/review")]
    [ProducesResponseType(typeof(ApiResponse<ChargerDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<ApiResponse<ChargerDto>>> Review(
        int id,
        ReviewChargerRequest request,
        CancellationToken cancellationToken)
    {
        var charger = await _chargers.ReviewAsync(id, request, cancellationToken);

        var message = request.Approve
            ? $"{charger.Name} is now on the map."
            : $"{charger.Name} was turned down.";

        return Ok(ApiResponse<ChargerDto>.Ok(charger, message));
    }

    /// <summary>
    /// Registers a new station or home charger.
    /// </summary>
    /// <remarks>
    /// A home sends exactly one bay; a station sends one per plug. Opening hours are
    /// <b>"HH:mm"</b> on a 15 minute mark, and leaving them out means open all day.
    /// <br/>
    /// The place is saved as <b>Pending</b> and does not appear on the map until an
    /// administrator approves it.
    /// </remarks>
    [HasPermission(Permissions.Chargers.Create)]
    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<ChargerDto>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse<ChargerDto>>> Create(
        CreateChargerRequest request,
        CancellationToken cancellationToken)
    {
        var charger = await _chargers.CreateAsync(request, cancellationToken);

        return CreatedAtAction(
            nameof(GetById),
            new { id = charger.Id },
            ApiResponse<ChargerDto>.Ok(charger, "Sent to an administrator for approval."));
    }
}
