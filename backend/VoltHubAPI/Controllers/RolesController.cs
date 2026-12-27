namespace VoltHubAPI.Controllers;

using Microsoft.AspNetCore.Mvc;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Roles;
using VoltHub.Application.Features.Roles.Dtos;
using VoltHub.Domain.Constants;
using VoltHubAPI.Authorization;

/// <summary>
/// Administration of roles and what each one may do. A role is a named bundle of
/// permissions; the three the platform ships with are Admin, Station Owner and EV Driver.
/// Permissions are never granted to a person directly - only to a role they hold.
/// </summary>
[ApiController]
[Route("api/roles")]
[Produces("application/json")]
public class RolesController : ControllerBase
{
    private readonly IRoleService _roles;

    public RolesController(IRoleService roles) => _roles = roles;

    /// <summary>
    /// A page of roles with their permissions.
    /// </summary>
    [HasPermission(Permissions.Roles.View)]
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<PagedResult<RoleDto>>), StatusCodes.Status200OK)]
    public async Task<ActionResult<ApiResponse<PagedResult<RoleDto>>>> GetAll(
        [FromQuery] RoleFilter filter,
        CancellationToken cancellationToken)
    {
        var page = await _roles.GetPagedAsync(filter, cancellationToken);

        return Ok(ApiResponse<PagedResult<RoleDto>>.Ok(page));
    }

    /// <summary>
    /// One role with the full list of permissions it grants.
    /// </summary>
    [HasPermission(Permissions.Roles.View)]
    [HttpGet("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse<RoleDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ApiResponse<RoleDto>>> GetById(int id, CancellationToken cancellationToken)
    {
        var role = await _roles.GetByIdAsync(id, cancellationToken);

        return Ok(ApiResponse<RoleDto>.Ok(role));
    }

    /// <summary>
    /// Creates a new role, optionally with its permissions already set.
    /// </summary>
    [HasPermission(Permissions.Roles.Create)]
    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<RoleDto>), StatusCodes.Status201Created)]
    public async Task<ActionResult<ApiResponse<RoleDto>>> Create(
        CreateRoleRequest request,
        CancellationToken cancellationToken)
    {
        var role = await _roles.CreateAsync(request, cancellationToken);

        return CreatedAtAction(
            nameof(GetById),
            new { id = role.Id },
            ApiResponse<RoleDto>.Ok(role, "Role created."));
    }

    /// <summary>
    /// Renames a role or changes its description.
    /// </summary>
    /// <remarks>
    /// <b>409</b> for a name another role already uses, and for the three built in roles,
    /// which cannot be renamed because the code refers to them by name.
    /// </remarks>
    [HasPermission(Permissions.Roles.Update)]
    [HttpPut("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse<RoleDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse<RoleDto>>> Update(
        int id,
        UpdateRoleRequest request,
        CancellationToken cancellationToken)
    {
        var role = await _roles.UpdateAsync(id, request, cancellationToken);

        return Ok(ApiResponse<RoleDto>.Ok(role, "Role updated."));
    }

    /// <summary>
    /// Deletes a role.
    /// </summary>
    /// <remarks>
    /// <b>409</b> while any user still holds it, and for the three built in roles.
    /// </remarks>
    [HasPermission(Permissions.Roles.Delete)]
    [HttpDelete("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ApiResponse>> Delete(int id, CancellationToken cancellationToken)
    {
        await _roles.DeleteAsync(id, cancellationToken);

        return Ok(ApiResponse.Ok("Role deleted."));
    }

    /// <summary>
    /// Replaces the whole set of permissions on one role.
    /// </summary>
    /// <remarks>
    /// Send every permission the role should end up with: whatever is missing from the
    /// list is taken away. <b>400</b> names any permission that does not exist - take the
    /// spellings from <b>GET /api/permissions</b>.
    /// <br/>
    /// Holders only pick up the change in their next token, so they should sign in again,
    /// or refresh, for it to take effect.
    /// </remarks>
    [HasPermission(Permissions.Roles.ManagePermissions)]
    [HttpPut("{id:int}/permissions")]
    [ProducesResponseType(typeof(ApiResponse<RoleDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<ApiResponse<RoleDto>>> AssignPermissions(
        int id,
        AssignPermissionsRequest request,
        CancellationToken cancellationToken)
    {
        var role = await _roles.AssignPermissionsAsync(id, request, cancellationToken);

        return Ok(ApiResponse<RoleDto>.Ok(role, "Permissions updated."));
    }
}
