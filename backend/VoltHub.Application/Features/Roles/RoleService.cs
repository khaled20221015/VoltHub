namespace VoltHub.Application.Features.Roles;

using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Roles.Dtos;
using VoltHub.Domain.Entities;

public class RoleService : IRoleService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IDateTimeProvider _clock;

    public RoleService(IUnitOfWork unitOfWork, IDateTimeProvider clock)
    {
        _unitOfWork = unitOfWork;
        _clock      = clock;
    }

    public async Task<PagedResult<RoleDto>> GetPagedAsync(RoleFilter filter, CancellationToken cancellationToken = default)
    {
        var page  = await _unitOfWork.Roles.GetPagedAsync(filter, cancellationToken);
        var items = new List<RoleDto>(page.Items.Count);

        foreach (var role in page.Items)
        {
            items.Add(role.ToDto(await _unitOfWork.Roles.CountUsersAsync(role.Id, cancellationToken)));
        }

        return new PagedResult<RoleDto>(items, page.TotalCount, page.PageNumber, page.PageSize);
    }

    public async Task<RoleDto> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        var role = await _unitOfWork.Roles.GetByIdAsync(id, includePermissions: true, cancellationToken)
                   ?? throw new NotFoundException("Role", id);

        return role.ToDto(await _unitOfWork.Roles.CountUsersAsync(role.Id, cancellationToken));
    }

    public async Task<RoleDto> CreateAsync(CreateRoleRequest request, CancellationToken cancellationToken = default)
    {
        if (await _unitOfWork.Roles.NameExistsAsync(Normalize(request.Name), null, cancellationToken))
        {
            throw new ConflictException($"A role named '{request.Name}' already exists.");
        }

        var permissionIds = await ResolvePermissionIdsAsync(request.Permissions, cancellationToken);

        var role = new Role
        {
            Name           = request.Name.Trim(),
            NormalizedName = Normalize(request.Name),
            Description    = request.Description?.Trim(),
            IsSystemRole   = false
        };

        await _unitOfWork.Roles.AddAsync(role, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        if (permissionIds.Count > 0)
        {
            await _unitOfWork.Roles.ReplacePermissionsAsync(role.Id, permissionIds, cancellationToken);
            await _unitOfWork.SaveChangesAsync(cancellationToken);
        }

        return await GetByIdAsync(role.Id, cancellationToken);
    }

    public async Task<RoleDto> UpdateAsync(int id, UpdateRoleRequest request, CancellationToken cancellationToken = default)
    {
        var role = await _unitOfWork.Roles.GetByIdAsync(id, includePermissions: true, cancellationToken)
                   ?? throw new NotFoundException("Role", id);

        if (role.IsSystemRole && !string.Equals(role.Name, request.Name.Trim(), StringComparison.Ordinal))
        {
            throw new ConflictException($"The built in role '{role.Name}' cannot be renamed.");
        }

        if (await _unitOfWork.Roles.NameExistsAsync(Normalize(request.Name), id, cancellationToken))
        {
            throw new ConflictException($"A role named '{request.Name}' already exists.");
        }

        role.Name           = request.Name.Trim();
        role.NormalizedName = Normalize(request.Name);
        role.Description    = request.Description?.Trim();

        _unitOfWork.Roles.Update(role);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return await GetByIdAsync(role.Id, cancellationToken);
    }

    public async Task DeleteAsync(int id, CancellationToken cancellationToken = default)
    {
        var role = await _unitOfWork.Roles.GetByIdAsync(id, cancellationToken: cancellationToken)
                   ?? throw new NotFoundException("Role", id);

        if (role.IsSystemRole)
        {
            throw new ConflictException($"The built in role '{role.Name}' cannot be deleted.");
        }

        var userCount = await _unitOfWork.Roles.CountUsersAsync(role.Id, cancellationToken);

        if (userCount > 0)
        {
            throw new ConflictException($"This role is still assigned to {userCount} user(s). Remove it from them first.");
        }

        role.IsDeleted = true;
        role.DeletedAt = _clock.UtcNow;

        _unitOfWork.Roles.Update(role);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<RoleDto> AssignPermissionsAsync(int id, AssignPermissionsRequest request, CancellationToken cancellationToken = default)
    {
        var role = await _unitOfWork.Roles.GetByIdAsync(id, includePermissions: true, cancellationToken)
                   ?? throw new NotFoundException("Role", id);

        var permissionIds = await ResolvePermissionIdsAsync(request.Permissions, cancellationToken);

        await _unitOfWork.Roles.ReplacePermissionsAsync(role.Id, permissionIds, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return await GetByIdAsync(role.Id, cancellationToken);
    }

    private async Task<IReadOnlyList<int>> ResolvePermissionIdsAsync(IEnumerable<string> names, CancellationToken cancellationToken)
    {
        var requested = names
            .Where(name => !string.IsNullOrWhiteSpace(name))
            .Select(name => name.Trim())
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList();

        if (requested.Count == 0)
        {
            return Array.Empty<int>();
        }

        var found   = await _unitOfWork.Permissions.GetByNamesAsync(requested, cancellationToken);
        var missing = requested
            .Except(found.Select(permission => permission.Name), StringComparer.OrdinalIgnoreCase)
            .ToList();

        if (missing.Count > 0)
        {
            throw new AppValidationException(new Dictionary<string, string[]>
            {
                [nameof(AssignPermissionsRequest.Permissions)] = new[]
                {
                    $"Unknown permission(s): {string.Join(", ", missing)}."
                }
            });
        }

        return found.Select(permission => permission.Id).ToList();
    }

    private static string Normalize(string value) => value.Trim().ToUpperInvariant();
}
