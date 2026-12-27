namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;

/// <summary>
/// "Is this the VoltHub API?" The phone app knocks here on every address of its Wi-Fi
/// to find the laptop by itself, the same way the API knocks on the board's /status.
/// </summary>
[ApiController]
[Route("api/health")]
[Produces("application/json")]
public class HealthController : ControllerBase
{
    public const string Name = "VoltHub";

    /// <summary>
    /// Answers <c>"VoltHub"</c>. No token needed, and nothing is read from the database,
    /// so the answer is quick even when many phones look at once.
    /// </summary>
    [AllowAnonymous]
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<string>), StatusCodes.Status200OK)]
    public ActionResult<ApiResponse<string>> Get() =>
        Ok(ApiResponse<string>.Ok(Name, "The VoltHub API is running."));
}
