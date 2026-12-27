namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Auth;
using VoltHub.Application.Features.Auth.Dtos;

/// <summary>
/// Accounts and tokens: register, sign in, refresh, and reset a forgotten password.
/// Most journeys start here, because every other controller needs the token this one
/// hands out.
/// </summary>
[ApiController]
[Route("api/auth")]
[Produces("application/json")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _auth;
    private readonly IPasswordResetService _passwordReset;

    public AuthController(IAuthService auth, IPasswordResetService passwordReset)
    {
        _auth          = auth;
        _passwordReset = passwordReset;
    }

    /// <summary>
    /// Opens a new account. It does not sign you in.
    /// </summary>
    /// <remarks>
    /// Pick one role: <b>EV Driver</b> or <b>Station Owner</b>. Any other value, "Admin"
    /// included, is refused with 400 - an administrator can only be created by another
    /// administrator through <b>POST /api/users</b>.
    /// <br/>
    /// An EV Driver is given a wallet with a 5 JOD welcome credit in the same transaction,
    /// so there is never a driver without a wallet. Call <b>POST /api/auth/login</b> next.
    /// </remarks>
    [AllowAnonymous]
    [HttpPost("register")]
    [ProducesResponseType(typeof(ApiResponse<CurrentUserDto>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse<CurrentUserDto>>> Register(
        RegisterRequest request,
        CancellationToken cancellationToken)
    {
        var user = await _auth.RegisterAsync(request, cancellationToken);

        return StatusCode(
            StatusCodes.Status201Created,
            ApiResponse<CurrentUserDto>.Ok(user, "Account created. You can sign in now."));
    }

    /// <summary>
    /// Exchanges a user name or email plus a password for a token.
    /// </summary>
    /// <remarks>
    /// The answer carries <b>accessToken</b> (good for 60 minutes), <b>refreshToken</b>
    /// (7 days) and the signed in user with their roles and permissions.
    /// <br/>
    /// In Swagger: copy the accessToken, press <b>Authorize</b> at the top of this page,
    /// paste it, and every padlocked endpoint below starts working.
    /// </remarks>
    [AllowAnonymous]
    [HttpPost("login")]
    [ProducesResponseType(typeof(ApiResponse<AuthResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<ApiResponse<AuthResponse>>> Login(
        LoginRequest request,
        CancellationToken cancellationToken)
    {
        var result = await _auth.LoginAsync(request, cancellationToken);

        return Ok(ApiResponse<AuthResponse>.Ok(result, "Signed in successfully."));
    }

    /// <summary>
    /// Trades a refresh token for a fresh pair, without asking for the password again.
    /// </summary>
    /// <remarks>
    /// The refresh token you send stops working the moment this succeeds, so a stolen one
    /// is only useful until the real owner next refreshes.
    /// </remarks>
    [AllowAnonymous]
    [HttpPost("refresh")]
    [ProducesResponseType(typeof(ApiResponse<AuthResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<ApiResponse<AuthResponse>>> Refresh(
        RefreshTokenRequest request,
        CancellationToken cancellationToken)
    {
        var result = await _auth.RefreshAsync(request, cancellationToken);

        return Ok(ApiResponse<AuthResponse>.Ok(result, "Token refreshed."));
    }

    /// <summary>
    /// Ends this one session by revoking the refresh token you send.
    /// </summary>
    /// <remarks>
    /// An access token already issued keeps working until it expires. That is deliberate:
    /// it is never looked up in the database, which is what makes authorising a call free.
    /// </remarks>
    [HttpPost("logout")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse>> Logout(
        RefreshTokenRequest request,
        CancellationToken cancellationToken)
    {
        await _auth.LogoutAsync(request, cancellationToken);

        return Ok(ApiResponse.Ok("Signed out."));
    }

    /// <summary>
    /// Revokes every refresh token on this account, on all devices.
    /// </summary>
    /// <remarks>
    /// For a lost phone. The same thing happens by itself whenever a password is changed
    /// or reset.
    /// </remarks>
    [HttpPost("logout-all")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse>> LogoutEverywhere(CancellationToken cancellationToken)
    {
        await _auth.LogoutEverywhereAsync(cancellationToken);

        return Ok(ApiResponse.Ok("Signed out of all devices."));
    }

    /// <summary>
    /// The signed in user, as the token describes them.
    /// </summary>
    /// <remarks>
    /// Name, email, roles and the full list of permissions. The Flutter app reads this to
    /// decide which screens to show.
    /// </remarks>
    [HttpGet("me")]
    [ProducesResponseType(typeof(ApiResponse<CurrentUserDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<ApiResponse<CurrentUserDto>>> Me(CancellationToken cancellationToken)
    {
        var user = await _auth.GetCurrentUserAsync(cancellationToken);

        return Ok(ApiResponse<CurrentUserDto>.Ok(user));
    }

    /// <summary>
    /// Changes your own password, knowing the current one.
    /// </summary>
    /// <remarks>
    /// Every other session is signed out afterwards. For a password you have forgotten,
    /// use the three forgot-password endpoints instead.
    /// </remarks>
    [HttpPost("change-password")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse>> ChangePassword(
        ChangePasswordRequest request,
        CancellationToken cancellationToken)
    {
        await _auth.ChangePasswordAsync(request, cancellationToken);

        return Ok(ApiResponse.Ok("Password changed. Please sign in again on your other devices."));
    }

    /// <summary>
    /// Step 1 of 3: emails a 6 digit code to the address given.
    /// </summary>
    /// <remarks>
    /// Answers <b>200 OK</b> even when no account uses that email, so this endpoint cannot
    /// be used to find out which addresses are registered. The code is short lived and
    /// single use.
    /// </remarks>
    [AllowAnonymous]
    [HttpPost("forgot-password")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse>> ForgotPassword(
        ForgotPasswordRequest request,
        CancellationToken cancellationToken)
    {
        await _passwordReset.SendCodeAsync(request, cancellationToken);

        return Ok(ApiResponse.Ok("If this email has a VoltHub account, a code is on its way."));
    }

    /// <summary>
    /// Step 2 of 3: checks the code from the email without changing anything yet.
    /// </summary>
    /// <remarks>
    /// Lets the app move on to the new-password screen only once the code is known to be
    /// right, instead of failing after the user has typed a new password twice.
    /// </remarks>
    [AllowAnonymous]
    [HttpPost("verify-reset-code")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse>> VerifyResetCode(
        VerifyResetCodeRequest request,
        CancellationToken cancellationToken)
    {
        await _passwordReset.VerifyCodeAsync(request, cancellationToken);

        return Ok(ApiResponse.Ok("Code accepted. Choose a new password."));
    }

    /// <summary>
    /// Step 3 of 3: sets a new password using that same code.
    /// </summary>
    /// <remarks>
    /// The code is spent here, and every session on the account is signed out.
    /// </remarks>
    [AllowAnonymous]
    [HttpPost("reset-password")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse>> ResetPassword(
        ForgotPasswordResetRequest request,
        CancellationToken cancellationToken)
    {
        await _passwordReset.ResetPasswordAsync(request, cancellationToken);

        return Ok(ApiResponse.Ok("Password changed. Sign in with your new password."));
    }
}
