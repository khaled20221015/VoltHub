namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Device;
using VoltHub.Application.Features.Device.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// The real ESP32 board behind the demo station: its three lamps, which stand for Bay 1,
/// Bay 2 and Bay 3, and the notices it raises. The API talks to the board over plain HTTP
/// on the local network, so every endpoint here answers <b>503</b> through
/// <b>boardStatusCode</b> when the board is off or off the WiFi, rather than failing.
/// </summary>
[ApiController]
[Route("api/device")]
[Produces("application/json")]
public class DeviceController : ControllerBase
{
    private readonly IDeviceService _device;

    public DeviceController(IDeviceService device) => _device = device;

    /// <summary>
    /// The lamps the database knows about, and which bay each one belongs to.
    /// </summary>
    /// <remarks>
    /// Read from the <b>Leds</b> table, not from the board, so it answers even with the
    /// board unplugged. Each lamp is named after its bay: Bay 1, Bay 2 and Bay 3 of the demo station.
    /// </remarks>
    [HasPermission(Permissions.Device.View)]
    [HttpGet("leds")]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<LedDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<LedDto>>>> GetLeds(CancellationToken cancellationToken)
    {
        var leds = await _device.GetLedsAsync(cancellationToken);

        return Ok(ApiResponse<IReadOnlyList<LedDto>>.Ok(leds));
    }

    /// <summary>
    /// Asks the board itself what all of its lamps are doing.
    /// </summary>
    /// <remarks>
    /// <b>boardStatusCode</b> is what the board answered, and <b>reachable</b> is false when
    /// it never answered at all.
    /// </remarks>
    [HasPermission(Permissions.Device.View)]
    [HttpGet("status")]
    [ProducesResponseType(typeof(ApiResponse<DeviceReplyDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<DeviceReplyDto>>> GetAllStatus(CancellationToken cancellationToken)
    {
        var reply = await _device.GetAllStatusAsync(cancellationToken);

        return Ok(ApiResponse<DeviceReplyDto>.Ok(reply));
    }

    /// <summary>
    /// Notices the board has raised, such as the cable being pulled out.
    /// </summary>
    /// <remarks>
    /// The board remembers which lamp lost its cable. The background meter reads the same
    /// thing every 2 seconds, so a driver's charging screen learns about a disconnect
    /// without this endpoint being called at all.
    /// </remarks>
    [HasPermission(Permissions.Device.View)]
    [HttpGet("notifications")]
    [ProducesResponseType(typeof(ApiResponse<ChargingNotificationsDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<ChargingNotificationsDto>>> GetNotifications(CancellationToken cancellationToken)
    {
        var reply = await _device.GetNotificationsAsync(cancellationToken);

        return Ok(ApiResponse<ChargingNotificationsDto>.Ok(reply));
    }

    /// <summary>
    /// Asks the board about one lamp by name.
    /// </summary>
    /// <remarks>
    /// <b>404</b> when no lamp of that name exists in the <b>Leds</b> table.
    /// </remarks>
    [HasPermission(Permissions.Device.View)]
    [HttpGet("leds/{led}/status")]
    [ProducesResponseType(typeof(ApiResponse<DeviceReplyDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<DeviceReplyDto>>> GetLedStatus(
        string led,
        CancellationToken cancellationToken)
    {
        var reply = await _device.GetLedStatusAsync(led, cancellationToken);

        return Ok(ApiResponse<DeviceReplyDto>.Ok(reply));
    }

    /// <summary>
    /// Switches one lamp on or off.
    /// </summary>
    /// <remarks>
    /// The board refuses with <b>403</b> while a booking holds that bay and its 6 digit code
    /// has not been typed on the keypad - the lamp belongs to the driver, not to whoever
    /// calls the API. The answer then carries <b>success: false</b> and says why in
    /// <b>message</b>, with the board's own code in <b>boardStatusCode</b>.
    /// <br/>
    /// Kept open to any signed in user on purpose, so the board can be tried out from this
    /// page without setting up a permission first.
    /// </remarks>
    //[HasPermission(Permissions.Device.Control)]
    [HttpPost("leds")]
    [ProducesResponseType(typeof(ApiResponse<DeviceReplyDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<DeviceReplyDto>>> ChangeLed(
        ChangeLedRequest request,
        CancellationToken cancellationToken)
    {
        var reply = await _device.ChangeLedAsync(request, cancellationToken);

        if (reply.BoardStatusCode is >= 200 and < 300)
        {
            return Ok(ApiResponse<DeviceReplyDto>.Ok(
                reply,
                $"{request.Led} LED switched {(request.On ? "on" : "off")}."));
        }

        var failure = ApiResponse<DeviceReplyDto>.Fail(DescribeRefusal(request.Led, reply));
        failure.Data = reply;

        return Ok(failure);
    }

    private static string DescribeRefusal(string led, DeviceReplyDto reply) => reply.BoardStatusCode switch
    {
        403 => $"{led} LED is locked. The booking running on its bay has to type its code on the keypad and press # first.",
        404 => $"The board does not know a LED called {led}. Check the sketch uses the same name as the Leds table.",
        503 => "The ESP32 board is not reachable.",
        _   => $"The board refused the request with status {reply.BoardStatusCode}."
    };
}
