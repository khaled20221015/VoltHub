namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Owners;
using VoltHub.Application.Features.Owners.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// The Station Owner's own screens. There is no owner id in any route: you only ever see
/// the places you registered.
/// </summary>
[ApiController]
[Route("api/owner")]
[Produces("application/json")]
public class OwnerController : ControllerBase
{
    private readonly IOwnerService _owner;

    public OwnerController(IOwnerService owner) => _owner = owner;

    /// <summary>
    /// Every place you registered, and what each of its bays is doing right now.
    /// </summary>
    /// <remarks>
    /// Approved places come first. For each bay: <b>nowStatus</b> is Available, InUse (with
    /// <b>busyUntil</b>), Closed or Offline, plus how many bookings start today and which
    /// one is next.
    /// <br/>
    /// This screen is read only - an owner does not switch their own bays on and off here.
    /// <b>dashboardUnlocked</b> says whether the earnings dashboard below is open to you,
    /// which needs 5 or more approved places.
    /// </remarks>
    [HasPermission(Permissions.Chargers.View)]
    [HttpGet("status")]
    [ProducesResponseType(typeof(ApiResponse<OwnerStatusDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<OwnerStatusDto>>> GetStatus(CancellationToken cancellationToken)
    {
        var status = await _owner.GetStatusAsync(cancellationToken);

        return Ok(ApiResponse<OwnerStatusDto>.Ok(status));
    }

    /// <summary>
    /// What each of your approved places earned this month.
    /// </summary>
    /// <remarks>
    /// Earnings are the charging cost paid into your wallet when a booking ends, or just
    /// the part that really charged when a driver stops early. The booking fee belongs to
    /// the platform and is not in here.
    /// <br/>
    /// <b>busyHours</b> gives, for each hour of the day, how many of your bays a booking
    /// held on average this month.
    /// <br/>
    /// Refused with <b>400</b> while you run fewer than 5 approved places.
    /// </remarks>
    [HasPermission(Permissions.Chargers.View)]
    [HttpGet("dashboard")]
    [ProducesResponseType(typeof(ApiResponse<OwnerDashboardDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse<OwnerDashboardDto>>> GetDashboard(CancellationToken cancellationToken)
    {
        var dashboard = await _owner.GetDashboardAsync(cancellationToken);

        return Ok(ApiResponse<OwnerDashboardDto>.Ok(dashboard));
    }
}
