namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Bookings;
using VoltHub.Application.Features.Bookings.Dtos;
using VoltHub.Application.Features.Charging;
using VoltHub.Application.Features.Charging.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// Booking a bay and living through the charging session: free slots, paying, cancelling,
/// the live meter, and ending early. There is no driver id in any route - the booking is
/// tied to whoever the token says you are.
/// </summary>
[ApiController]
[Route("api/bookings")]
[Produces("application/json")]
public class BookingsController : ControllerBase
{
    private readonly IBookingService _bookings;
    private readonly IChargingService _charging;

    public BookingsController(IBookingService bookings, IChargingService charging)
    {
        _bookings = bookings;
        _charging = charging;
    }

    /// <summary>
    /// Free and taken slots for one charging place on one day.
    /// </summary>
    /// <remarks>
    /// Leave <b>date</b> out for today. The answer gives the opening hours, every bay, and
    /// each bay's taken ranges, so the app can draw the day without asking again.
    /// <br/>
    /// Everything sits on a 15 minute grid, and a booking may run from 15 minutes to
    /// 4 hours.
    /// </remarks>
    [HasPermission(Permissions.Bookings.View)]
    [HttpGet("availability")]
    [ProducesResponseType(typeof(ApiResponse<AvailabilityDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<AvailabilityDto>>> GetAvailability(
        [FromQuery] int chargerId,
        [FromQuery] DateOnly? date,
        CancellationToken cancellationToken)
    {
        var availability = await _bookings.GetAvailabilityAsync(chargerId, date, cancellationToken);

        return Ok(ApiResponse<AvailabilityDto>.Ok(availability));
    }

    /// <summary>
    /// Books a bay and takes the money from your wallet.
    /// </summary>
    /// <remarks>
    /// EV Drivers only: an Admin or a Station Owner is refused with <b>403</b>.
    /// <br/>
    /// <b>409 Conflict</b> means somebody took that slot first. <b>400</b> covers a slot off
    /// the 15 minute grid, a length outside 15 minutes to 4 hours, a time outside the
    /// opening hours, a start in the past, or too little money in the wallet.
    /// <br/>
    /// What is taken is the charging cost plus a fixed booking fee. The fee goes to the
    /// platform immediately and is never refunded; the charging part is only settled
    /// once the session is over. A metered bay also gets a 6 digit <b>accessCode</b> for
    /// the keypad, which works only inside the booked time.
    /// </remarks>
    [HasPermission(Permissions.Bookings.Create)]
    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<BookingDto>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse<BookingDto>>> Create(
        CreateBookingRequest request,
        CancellationToken cancellationToken)
    {
        var booking = await _bookings.CreateAsync(request, cancellationToken);

        return StatusCode(
            StatusCodes.Status201Created,
            ApiResponse<BookingDto>.Ok(
                booking,
                $"Booked. {booking.TotalCharged:0.00} {booking.Currency} was taken from your wallet."));
    }

    /// <summary>
    /// Cancels a booking of yours and frees the bay.
    /// </summary>
    /// <remarks>
    /// Refunds the charging cost for the time not used, to the minute. The booking fee is
    /// kept. Cancelling after the slot has run out gives nothing back, and the answer
    /// says so in <b>message</b>.
    /// </remarks>
    [HasPermission(Permissions.Bookings.Cancel)]
    [HttpPost("{id:int}/cancel")]
    [ProducesResponseType(typeof(ApiResponse<BookingDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<BookingDto>>> Cancel(int id, CancellationToken cancellationToken)
    {
        var booking = await _bookings.CancelAsync(id, cancellationToken);

        var message = booking.RefundAmount > 0
            ? $"Cancelled. {booking.RefundAmount:0.00} {booking.Currency} went back to your wallet; the {booking.BookingFee:0.00} {booking.Currency} fee is not refunded."
            : $"Cancelled. Nothing to refund: the time was used up and the {booking.BookingFee:0.00} {booking.Currency} fee is not refunded.";

        return Ok(ApiResponse<BookingDto>.Ok(booking, message));
    }

    /// <summary>
    /// The live state of a charging session: energy, money and the battery.
    /// </summary>
    /// <remarks>
    /// This is what the app's charging screen polls every couple of seconds.
    /// <br/>
    /// <b>chargedSeconds</b> counts only the time the cable was really plugged in and
    /// powered, so unplugged minutes are free. <b>energyKWh</b> and <b>moneySoFar</b> are
    /// worked out from it, and <b>batteryPercent</b> is how full the demo battery is - it
    /// takes 5 minutes of real charging to fill.
    /// <br/>
    /// <b>state</b> tells the app what to draw: <b>Charging</b>, <b>Disconnected</b> (the
    /// cable was pulled and we are waiting for an answer), <b>Waiting</b>, <b>BatteryFull</b>
    /// or <b>Ended</b>. On a bay with no board <b>isMetered</b> is false and the whole slot
    /// is simply billed.
    /// </remarks>
    [HasPermission(Permissions.Bookings.View)]
    [HttpGet("{id:int}/charging")]
    [ProducesResponseType(typeof(ApiResponse<ChargingSessionDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<ChargingSessionDto>>> GetCharging(
        int id, CancellationToken cancellationToken)
    {
        var session = await _charging.GetAsync(id, cancellationToken);

        return Ok(ApiResponse<ChargingSessionDto>.Ok(session));
    }

    /// <summary>
    /// Answers "yes, carry on" after the cable was pulled out.
    /// </summary>
    /// <remarks>
    /// When the board reports the cable gone, the meter freezes and the driver is asked
    /// whether to keep the session. This is the yes: the booking keeps its bay and the
    /// meter starts again the moment the cable is plugged back in.
    /// <br/>
    /// Plugging the cable back in by itself counts as a yes too, so this endpoint is only
    /// needed when the driver answers from the app first.
    /// </remarks>
    [HasPermission(Permissions.Bookings.View)]
    [HttpPost("{id:int}/charging/continue")]
    [ProducesResponseType(typeof(ApiResponse<ChargingSessionDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse<ChargingSessionDto>>> ContinueCharging(
        int id, CancellationToken cancellationToken)
    {
        var session = await _charging.ContinueAsync(id, cancellationToken);

        return Ok(ApiResponse<ChargingSessionDto>.Ok(session, "Carrying on. Plug the charger back in to start again."));
    }

    /// <summary>
    /// Ends the session now, switches the lamp off and refunds the rest.
    /// </summary>
    /// <remarks>
    /// The driver's "no" answer after a disconnect, and also the <b>End charging</b> button,
    /// which works at any time during a session.
    /// <br/>
    /// You are billed for the minutes that really charged, rounded up, and the rest of the
    /// charging cost goes back to your wallet; the station owner is paid only for those
    /// same minutes. The booking fee stays with the platform. The answer is the final
    /// receipt, with <b>refundAmount</b> and the money each side ended up with.
    /// <br/>
    /// The battery filling up triggers exactly this, by itself.
    /// </remarks>
    [HasPermission(Permissions.Bookings.Cancel)]
    [HttpPost("{id:int}/charging/end")]
    [ProducesResponseType(typeof(ApiResponse<ChargingSessionDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse<ChargingSessionDto>>> EndCharging(
        int id, CancellationToken cancellationToken)
    {
        var session = await _charging.EndAsync(id, cancellationToken);

        var message = session.RefundAmount > 0
            ? $"Charging ended. {session.RefundAmount:0.00} {session.Currency} went back to your wallet."
            : "Charging ended. The whole slot was charged for, so there is nothing to give back.";

        return Ok(ApiResponse<ChargingSessionDto>.Ok(session, message));
    }

    /// <summary>
    /// All of your bookings, newest first.
    /// </summary>
    /// <remarks>
    /// Each row carries the place and bay, the times, the money, the status, and the
    /// access code while it is still usable.
    /// </remarks>
    [HasPermission(Permissions.Bookings.View)]
    [HttpGet("mine")]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<BookingDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<BookingDto>>>> GetMine(CancellationToken cancellationToken)
    {
        var bookings = await _bookings.GetMineAsync(cancellationToken);

        return Ok(ApiResponse<IReadOnlyList<BookingDto>>.Ok(bookings));
    }
}
