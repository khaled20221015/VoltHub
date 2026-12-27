namespace VoltHub.Application.Features.Users;

using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Users.Dtos;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;

public class UserService : IUserService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IPasswordHasher _passwordHasher;
    private readonly ICurrentUserService _currentUser;
    private readonly IDateTimeProvider _clock;

    public UserService(
        IUnitOfWork unitOfWork,
        IPasswordHasher passwordHasher,
        ICurrentUserService currentUser,
        IDateTimeProvider clock)
    {
        _unitOfWork     = unitOfWork;
        _passwordHasher = passwordHasher;
        _currentUser    = currentUser;
        _clock          = clock;
    }

    public async Task<PagedResult<UserDto>> GetPagedAsync(UserFilter filter, CancellationToken cancellationToken = default)
    {
        var page = await _unitOfWork.Users.GetPagedAsync(filter, cancellationToken);

        return page.Map(user => user.ToDto());
    }

    public async Task<UserDto> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        var user = await _unitOfWork.Users.GetByIdAsync(id, includeRoles: true, cancellationToken)
                   ?? throw new NotFoundException("User", id);

        return user.ToDto();
    }

    public async Task<UserDto> CreateAsync(CreateUserRequest request, CancellationToken cancellationToken = default)
    {
        await GuardUniqueAsync(request.UserName, request.Email, cancellationToken);

        var roleIds = await ResolveRoleIdsAsync(request.RoleIds, cancellationToken);
        var now     = _clock.UtcNow;

        var user = new User
        {
            UserName           = request.UserName.Trim(),
            NormalizedUserName = Normalize(request.UserName),
            Email              = request.Email.Trim(),
            NormalizedEmail    = Normalize(request.Email),
            FullName           = request.FullName.Trim(),
            PhoneNumber  = request.PhoneNumber?.Trim(),
            PasswordHash = _passwordHasher.Hash(request.Password)
        };

        foreach (var roleId in roleIds)
        {
            user.UserRoles.Add(new UserRole { RoleId = roleId, AssignedAt = now });
        }

        await _unitOfWork.Users.AddAsync(user, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return await GetByIdAsync(user.Id, cancellationToken);
    }

    public async Task<UserDto> UpdateAsync(int id, UpdateUserRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _unitOfWork.Users.GetByIdAsync(id, includeRoles: true, cancellationToken)
                   ?? throw new NotFoundException("User", id);

        if (await _unitOfWork.Users.EmailExistsAsync(Normalize(request.Email), id, cancellationToken))
        {
            throw new ConflictException($"Email '{request.Email}' is already registered to another user.");
        }

        user.Email           = request.Email.Trim();
        user.NormalizedEmail = Normalize(request.Email);
        user.FullName        = request.FullName.Trim();
        user.PhoneNumber     = request.PhoneNumber?.Trim();

        _unitOfWork.Users.Update(user);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return user.ToDto();
    }

    public async Task DeleteAsync(int id, CancellationToken cancellationToken = default)
    {
        var user = await _unitOfWork.Users.GetByIdAsync(id, includeRoles: true, cancellationToken)
                   ?? throw new NotFoundException("User", id);

        if (user.Id == _currentUser.UserId)
        {
            throw new ConflictException("You cannot delete your own account.");
        }

        await GuardLastAdministratorAsync(user, cancellationToken);

        user.IsDeleted = true;
        user.DeletedAt = _clock.UtcNow;

        _unitOfWork.Users.Update(user);

        await _unitOfWork.RefreshTokens.RevokeAllForUserAsync(user.Id, _clock.UtcNow, _currentUser.IpAddress, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<UserDto> AssignRolesAsync(int id, AssignRolesRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _unitOfWork.Users.GetByIdAsync(id, includeRoles: true, cancellationToken)
                   ?? throw new NotFoundException("User", id);

        var roleIds = await ResolveRoleIdsAsync(request.RoleIds, cancellationToken);

        var keepsAdmin = await RoleIdsContainAdministratorAsync(roleIds, cancellationToken);

        if (!keepsAdmin)
        {
            await GuardLastAdministratorAsync(user, cancellationToken);
        }

        await _unitOfWork.Users.ReplaceRolesAsync(user.Id, roleIds, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return await GetByIdAsync(user.Id, cancellationToken);
    }

    public async Task ResetPasswordAsync(int id, ResetPasswordRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _unitOfWork.Users.GetByIdAsync(id, cancellationToken: cancellationToken)
                   ?? throw new NotFoundException("User", id);

        user.PasswordHash = _passwordHasher.Hash(request.NewPassword);

        _unitOfWork.Users.Update(user);

        await _unitOfWork.RefreshTokens.RevokeAllForUserAsync(user.Id, _clock.UtcNow, _currentUser.IpAddress, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    private async Task GuardUniqueAsync(string userName, string email, CancellationToken cancellationToken)
    {
        var errors = new Dictionary<string, string[]>();

        if (await _unitOfWork.Users.UserNameExistsAsync(Normalize(userName), null, cancellationToken))
        {
            errors[nameof(CreateUserRequest.UserName)] = new[] { $"User name '{userName}' is already taken." };
        }

        if (await _unitOfWork.Users.EmailExistsAsync(Normalize(email), null, cancellationToken))
        {
            errors[nameof(CreateUserRequest.Email)] = new[] { $"Email '{email}' is already registered." };
        }

        if (errors.Count > 0)
        {
            throw new AppValidationException(errors);
        }
    }

    private async Task<IReadOnlyList<int>> ResolveRoleIdsAsync(IEnumerable<int> requestedRoleIds, CancellationToken cancellationToken)
    {
        var requested = requestedRoleIds.Distinct().ToList();

        if (requested.Count == 0)
        {
            return Array.Empty<int>();
        }

        var existing = await _unitOfWork.Users.GetExistingRoleIdsAsync(requested, cancellationToken);
        var missing  = requested.Except(existing).ToList();

        if (missing.Count > 0)
        {
            throw new AppValidationException(new Dictionary<string, string[]>
            {
                [nameof(AssignRolesRequest.RoleIds)] = new[] { $"Unknown role id(s): {string.Join(", ", missing)}." }
            });
        }

        return existing;
    }

    private async Task<bool> RoleIdsContainAdministratorAsync(IEnumerable<int> roleIds, CancellationToken cancellationToken)
    {
        var administrator = await _unitOfWork.Roles.GetByNameAsync(RoleNames.Admin, cancellationToken);

        return administrator is not null && roleIds.Contains(administrator.Id);
    }

    private async Task GuardLastAdministratorAsync(User user, CancellationToken cancellationToken)
    {
        var isAdministrator = user.UserRoles.Any(userRole =>
            string.Equals(userRole.Role?.Name, RoleNames.Admin, StringComparison.OrdinalIgnoreCase));

        if (!isAdministrator)
        {
            return;
        }

        var administrator = await _unitOfWork.Roles.GetByNameAsync(RoleNames.Admin, cancellationToken);

        if (administrator is null)
        {
            return;
        }

        var administratorCount = await _unitOfWork.Roles.CountUsersAsync(administrator.Id, cancellationToken);

        if (administratorCount <= 1)
        {
            throw new ConflictException("The system must keep at least one administrator.");
        }
    }

    private static string Normalize(string value) => value.Trim().ToUpperInvariant();
}
