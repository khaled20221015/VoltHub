namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Permissions;
using VoltHub.Application.Features.Permissions.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// The catalogue of permissions the code knows about. Read only: permissions are declared
/// in the source and seeded into the database, never created over HTTP. Use this to see
/// the exact spellings to send to <b>PUT /api/roles/{id}/permissions</b>.
/// </summary>
[ApiController]
[Route("api/permissions")]
[Produces("application/json")]
public class PermissionsController : ControllerBase
{
    private readonly IPermissionService _permissions;

    public PermissionsController(IPermissionService permissions) => _permissions = permissions;

    /// <summary>
    /// Every permission, as one flat list.
    /// </summary>
    /// <remarks>
    /// Each name reads <b>Area.Action</b>, for example <b>Bookings.Create</b> or
    /// <b>Chargers.Approve</b>. These are exactly the strings an endpoint's
    /// <b>[HasPermission]</b> attribute asks for, and the ones carried inside a token.
    /// </remarks>
    [HasPermission(Permissions.PermissionsCatalog.View)]
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<PermissionDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<PermissionDto>>>> GetAll(CancellationToken cancellationToken)
    {
        var permissions = await _permissions.GetAllAsync(cancellationToken);

        return Ok(ApiResponse<IReadOnlyList<PermissionDto>>.Ok(permissions));
    }

    /// <summary>
    /// The same permissions, gathered by area.
    /// </summary>
    /// <remarks>
    /// What the admin screen draws: one section per area - Users, Roles, Chargers,
    /// Bookings, Wallet, Device - with its permissions inside, so a role can be built with
    /// tick boxes.
    /// </remarks>
    [HasPermission(Permissions.PermissionsCatalog.View)]
    [HttpGet("grouped")]
    [ProducesResponseType(typeof(ApiResponse<IReadOnlyList<PermissionGroupDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<PermissionGroupDto>>>> GetGrouped(CancellationToken cancellationToken)
    {
        var groups = await _permissions.GetGroupedAsync(cancellationToken);

        return Ok(ApiResponse<IReadOnlyList<PermissionGroupDto>>.Ok(groups));
    }
}
