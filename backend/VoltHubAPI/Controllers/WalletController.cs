namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Wallets;
using VoltHub.Application.Features.Wallets.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// The wallet every account gets: one balance in JOD and the list of payments behind it.
/// There is no user id in either route - you only ever see your own wallet.
/// </summary>
[ApiController]
[Route("api/wallet")]
[Produces("application/json")]
public class WalletController : ControllerBase
{
    private readonly IWalletService _wallet;

    public WalletController(IWalletService wallet) => _wallet = wallet;

    /// <summary>
    /// Your balance and your payment history.
    /// </summary>
    /// <remarks>
    /// Every row says what moved the money: a top-up, a booking being paid for, a refund,
    /// the platform's fee, or a payout to a station owner. The balance is always the sum
    /// of those rows, which is what makes the money auditable.
    /// </remarks>
    [HasPermission(Permissions.Wallet.View)]
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<WalletDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<WalletDto>>> GetMine(CancellationToken cancellationToken)
    {
        var wallet = await _wallet.GetMineAsync(cancellationToken);

        return Ok(ApiResponse<WalletDto>.Ok(wallet));
    }

    /// <summary>
    /// Adds money to your wallet with a card.
    /// </summary>
    /// <remarks>
    /// A demo top-up: no real payment provider is called, only the last 4 digits are kept,
    /// and the balance moves straight away.
    /// <br/>
    /// <b>400</b> for an amount that is not positive, or for one that would push the balance
    /// over the ceiling the wallet allows.
    /// </remarks>
    [HasPermission(Permissions.Wallet.TopUp)]
    [HttpPost("top-up")]
    [ProducesResponseType(typeof(ApiResponse<WalletDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse<WalletDto>>> TopUp(
        TopUpRequest request,
        CancellationToken cancellationToken)
    {
        var wallet = await _wallet.TopUpAsync(request, cancellationToken);

        return Ok(ApiResponse<WalletDto>.Ok(
            wallet,
            $"{request.Amount:0.00} {BookingPolicy.Currency} added to your wallet."));
    }
}
