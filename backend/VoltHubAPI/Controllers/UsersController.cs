namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Users;
using VoltHub.Application.Features.Users.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// Administration of accounts: listing, creating, editing, deleting and handing out roles.
/// Every endpoint here is an administrator's tool - a driver manages their own account
/// through /api/auth instead.
/// </summary>
[ApiController]
[Route("api/users")]
[Produces("application/json")]
public class UsersController : ControllerBase
{
    private readonly IUserService _users;

    public UsersController(IUserService users) => _users = users;

    /// <summary>
    /// A page of users, with search and filters.
    /// </summary>
    /// <remarks>
    /// Filter by <b>search</b> (name, user name or email), by <b>role</b>, or by
    /// <b>isActive</b>, and page with <b>pageNumber</b> and <b>pageSize</b>. The answer
    /// carries the total count so the app can draw the pager.
    /// </remarks>
    [HasPermission(Permissions.Users.View)]
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<PagedResult<UserDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<PagedResult<UserDto>>>> GetAll(
        [FromQuery] UserFilter filter,
        CancellationToken cancellationToken)
    {
        var page = await _users.GetPagedAsync(filter, cancellationToken);

        return Ok(ApiResponse<PagedResult<UserDto>>.Ok(page));
    }

    /// <summary>
    /// One user with their roles.
    /// </summary>
    [HasPermission(Permissions.Users.View)]
    [HttpGet("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse<UserDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<UserDto>>> GetById(int id, CancellationToken cancellationToken)
    {
        var user = await _users.GetByIdAsync(id, cancellationToken);

        return Ok(ApiResponse<UserDto>.Ok(user));
    }

    /// <summary>
    /// Creates an account directly, with any role, password included.
    /// </summary>
    /// <remarks>
    /// This is the only way to make another administrator; public registration refuses the
    /// Admin role. A new EV Driver gets a wallet here too.
    /// <br/>
    /// <b>400</b> for a user name or email already in use, or for a role that does not exist.
    /// </remarks>
    [HasPermission(Permissions.Users.Create)]
    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<UserDto>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse<UserDto>>> Create(
        CreateUserRequest request,
        CancellationToken cancellationToken)
    {
        var user = await _users.CreateAsync(request, cancellationToken);

        return CreatedAtAction(
            nameof(GetById),
            new { id = user.Id },
            ApiResponse<UserDto>.Ok(user, "User created."));
    }

    /// <summary>
    /// Edits a user's details, or switches the account off.
    /// </summary>
    /// <remarks>
    /// Set <b>isActive</b> to false to block someone from signing in without deleting
    /// anything they own.
    /// </remarks>
    [HasPermission(Permissions.Users.Update)]
    [HttpPut("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse<UserDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<UserDto>>> Update(
        int id,
        UpdateUserRequest request,
        CancellationToken cancellationToken)
    {
        var user = await _users.UpdateAsync(id, request, cancellationToken);

        return Ok(ApiResponse<UserDto>.Ok(user, "User updated."));
    }

    /// <summary>
    /// Deletes a user. The row is kept and marked deleted, not really removed.
    /// </summary>
    /// <remarks>
    /// A soft delete, so the bookings and payments that point at this user keep making
    /// sense. The account stops signing in and drops out of every listing.
    /// <br/>
    /// <b>409</b> when deleting them would leave the platform with no administrator.
    /// </remarks>
    [HasPermission(Permissions.Users.Delete)]
    [HttpDelete("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse>> Delete(int id, CancellationToken cancellationToken)
    {
        await _users.DeleteAsync(id, cancellationToken);

        return Ok(ApiResponse.Ok("User deleted."));
    }

    /// <summary>
    /// Replaces the whole set of roles on one user.
    /// </summary>
    /// <remarks>
    /// Send every role the user should end up with: whatever is missing from the list is
    /// taken away. Permissions follow from the roles, so the user's next token carries the
    /// new ones.
    /// </remarks>
    [HasPermission(Permissions.Users.ManageRoles)]
    [HttpPut("{id:int}/roles")]
    [ProducesResponseType(typeof(ApiResponse<UserDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<UserDto>>> AssignRoles(
        int id,
        AssignRolesRequest request,
        CancellationToken cancellationToken)
    {
        var user = await _users.AssignRolesAsync(id, request, cancellationToken);

        return Ok(ApiResponse<UserDto>.Ok(user, "Roles updated."));
    }

    /// <summary>
    /// Sets a new password for someone else, without their old one.
    /// </summary>
    /// <remarks>
    /// For an administrator helping a user who is locked out. All of that user's sessions
    /// are signed out.
    /// </remarks>
    [HasPermission(Permissions.Users.Update)]
    [HttpPost("{id:int}/reset-password")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse>> ResetPassword(
        int id,
        ResetPasswordRequest request,
        CancellationToken cancellationToken)
    {
        await _users.ResetPasswordAsync(id, request, cancellationToken);

        return Ok(ApiResponse.Ok("Password reset."));
    }
}
