namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Drivers;
using VoltHub.Application.Features.Drivers.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// The EV Driver's own reporting screens. There is no driver id in any route: you only
/// ever see your own numbers, read from the token.
/// </summary>
[ApiController]
[Route("api/driver")]
[Produces("application/json")]
public class DriverController : ControllerBase
{
    private readonly IDriverService _driver;

    public DriverController(IDriverService driver) => _driver = driver;

    /// <summary>
    /// What you have spent on charging: today, this week and this month.
    /// </summary>
    /// <remarks>
    /// Spending is the money that left your wallet and <i>stayed</i> gone: the booking fee,
    /// which is never refunded, plus the charging you were really billed for. Anything
    /// given back is not counted.
    /// <br/>
    /// A booking counts on the day it <i>started</i>, which is what "what I spent today"
    /// means to a person, rather than the day the money was finally settled.
    /// <br/>
    /// <b>days</b> has one row per day, oldest first and with no gaps, covering at least the
    /// last 30 days and always reaching back to the first of this month, so today,
    /// thisWeek and thisMonth can each be added up from it. The week starts on Saturday.
    /// <b>stations</b> says where this month's money went.
    /// </remarks>
    [HasPermission(Permissions.Bookings.View)]
    [HttpGet("spending")]
    [ProducesResponseType(typeof(ApiResponse<DriverSpendingDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<DriverSpendingDto>>> GetSpending(CancellationToken cancellationToken)
    {
        var spending = await _driver.GetSpendingAsync(cancellationToken);

        return Ok(ApiResponse<DriverSpendingDto>.Ok(spending));
    }
}
