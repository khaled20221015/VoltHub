namespace VoltHub.Application.Features.Auth;

using Microsoft.Extensions.Logging;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Auth.Dtos;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;

public class AuthService : IAuthService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IPasswordHasher _passwordHasher;
    private readonly ITokenService _tokenService;
    private readonly ICurrentUserService _currentUser;
    private readonly IDateTimeProvider _clock;
    private readonly ILogger<AuthService> _logger;

    public AuthService(
        IUnitOfWork unitOfWork,
        IPasswordHasher passwordHasher,
        ITokenService tokenService,
        ICurrentUserService currentUser,
        IDateTimeProvider clock,
        ILogger<AuthService> logger)
    {
        _unitOfWork     = unitOfWork;
        _passwordHasher = passwordHasher;
        _tokenService   = tokenService;
        _currentUser    = currentUser;
        _clock          = clock;
        _logger         = logger;
    }

    public async Task<CurrentUserDto> RegisterAsync(RegisterRequest request, CancellationToken cancellationToken = default)
    {
        var roleName = ResolveSelfServiceRole(request.Role);

        await GuardUniqueAsync(request.UserName, request.Email, cancellationToken);

        var role = await _unitOfWork.Roles.GetByNameAsync(roleName, cancellationToken)
                   ?? throw new ConflictException(
                       $"The '{roleName}' role is missing from the database. Restart the API so the seeder creates it.");

        var now = _clock.UtcNow;

        var user = new User
        {
            UserName           = request.UserName.Trim(),
            NormalizedUserName = Normalize(request.UserName),
            Email              = request.Email.Trim(),
            NormalizedEmail    = Normalize(request.Email),
            FullName           = request.FullName.Trim(),
            PhoneNumber  = string.IsNullOrWhiteSpace(request.PhoneNumber) ? null : request.PhoneNumber.Trim(),
            PasswordHash = _passwordHasher.Hash(request.Password)
        };

        user.UserRoles.Add(new UserRole { RoleId = role.Id, AssignedAt = now });

        if (roleName == RoleNames.EvDriver)
        {
            user.Wallet = Wallet.Open(Wallet.WelcomeCredit);
        }

        await _unitOfWork.Users.AddAsync(user, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("User {UserId} registered as {Role}.", user.Id, roleName);

        var roles       = await _unitOfWork.Users.GetRoleNamesAsync(user.Id, cancellationToken);
        var permissions = await _unitOfWork.Users.GetPermissionNamesAsync(user.Id, cancellationToken);

        return ToCurrentUserDto(user, roles, permissions);
    }

    private static string ResolveSelfServiceRole(string? requested)
    {
        var wanted = requested?.Trim() ?? string.Empty;

        var match = RoleNames.SelfServiceable.FirstOrDefault(
            name => string.Equals(name, wanted, StringComparison.OrdinalIgnoreCase));

        if (match is null)
        {
            throw new AppValidationException(new Dictionary<string, string[]>
            {
                [nameof(RegisterRequest.Role)] = new[]
                {
                    $"Choose one of: {string.Join(", ", RoleNames.SelfServiceable)}."
                }
            });
        }

        return match;
    }

    private async Task GuardUniqueAsync(string userName, string email, CancellationToken cancellationToken)
    {
        var errors = new Dictionary<string, string[]>();

        if (await _unitOfWork.Users.UserNameExistsAsync(Normalize(userName), null, cancellationToken))
        {
            errors[nameof(RegisterRequest.UserName)] = new[] { $"User name '{userName}' is already taken." };
        }

        if (await _unitOfWork.Users.EmailExistsAsync(Normalize(email), null, cancellationToken))
        {
            errors[nameof(RegisterRequest.Email)] = new[] { $"Email '{email}' is already registered." };
        }

        if (errors.Count > 0)
        {
            throw new AppValidationException(errors);
        }
    }

    private static string Normalize(string value) => value.Trim().ToUpperInvariant();

    public async Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _unitOfWork.Users.GetByUserNameOrEmailAsync(request.UserNameOrEmail, cancellationToken);

        if (user is null)
        {
            throw new UnauthorizedException("Invalid user name or password.");
        }

        var now = _clock.UtcNow;

        if (!_passwordHasher.Verify(request.Password, user.PasswordHash))
        {
            throw new UnauthorizedException("Invalid user name or password.");
        }

        var response = await IssueTokensAsync(user, now, cancellationToken);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("User {UserId} signed in.", user.Id);

        return response;
    }

    public async Task<AuthResponse> RefreshAsync(RefreshTokenRequest request, CancellationToken cancellationToken = default)
    {
        var stored = await _unitOfWork.RefreshTokens.GetByTokenAsync(request.RefreshToken, cancellationToken)
                     ?? throw new UnauthorizedException("Invalid refresh token.");

        var now = _clock.UtcNow;

        if (stored.RevokedAt is not null)
        {
            await _unitOfWork.RefreshTokens.RevokeAllForUserAsync(stored.UserId, now, _currentUser.IpAddress, cancellationToken);
            await _unitOfWork.SaveChangesAsync(cancellationToken);

            _logger.LogWarning("Revoked refresh token reused for user {UserId}. All sessions dropped.", stored.UserId);

            throw new UnauthorizedException("This session is no longer valid. Please sign in again.");
        }

        if (stored.IsExpired(now))
        {
            throw new UnauthorizedException("Refresh token has expired. Please sign in again.");
        }

        var user = stored.User ?? await _unitOfWork.Users.GetByIdAsync(stored.UserId, cancellationToken: cancellationToken)
                   ?? throw new UnauthorizedException("Invalid refresh token.");

        var response = await IssueTokensAsync(user, now, cancellationToken);

        stored.RevokedAt       = now;
        stored.RevokedByIp     = _currentUser.IpAddress;
        stored.ReplacedByToken = response.RefreshToken;
        _unitOfWork.RefreshTokens.Update(stored);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return response;
    }

    public async Task LogoutAsync(RefreshTokenRequest request, CancellationToken cancellationToken = default)
    {
        var stored = await _unitOfWork.RefreshTokens.GetByTokenAsync(request.RefreshToken, cancellationToken);

        if (stored is null || stored.RevokedAt is not null)
        {
            return;
        }

        stored.RevokedAt   = _clock.UtcNow;
        stored.RevokedByIp = _currentUser.IpAddress;
        _unitOfWork.RefreshTokens.Update(stored);

        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task LogoutEverywhereAsync(CancellationToken cancellationToken = default)
    {
        var userId = _currentUser.RequireUserId();

        await _unitOfWork.RefreshTokens.RevokeAllForUserAsync(userId, _clock.UtcNow, _currentUser.IpAddress, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<CurrentUserDto> GetCurrentUserAsync(CancellationToken cancellationToken = default)
    {
        var userId = _currentUser.RequireUserId();

        var user = await _unitOfWork.Users.GetByIdAsync(userId, includeRoles: true, cancellationToken)
                   ?? throw new UnauthorizedException("The signed in user no longer exists.");

        var roles       = user.UserRoles.Select(userRole => userRole.Role.Name).ToList();
        var permissions = await _unitOfWork.Users.GetPermissionNamesAsync(user.Id, cancellationToken);

        return ToCurrentUserDto(user, roles, permissions);
    }

    public async Task ChangePasswordAsync(ChangePasswordRequest request, CancellationToken cancellationToken = default)
    {
        var userId = _currentUser.RequireUserId();

        var user = await _unitOfWork.Users.GetByIdAsync(userId, cancellationToken: cancellationToken)
                   ?? throw new UnauthorizedException("The signed in user no longer exists.");

        if (!_passwordHasher.Verify(request.CurrentPassword, user.PasswordHash))
        {
            throw new AppValidationException(new Dictionary<string, string[]>
            {
                [nameof(request.CurrentPassword)] = new[] { "Current password is not correct." }
            });
        }

        user.PasswordHash = _passwordHasher.Hash(request.NewPassword);
        _unitOfWork.Users.Update(user);

        await _unitOfWork.RefreshTokens.RevokeAllForUserAsync(user.Id, _clock.UtcNow, _currentUser.IpAddress, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    private async Task<AuthResponse> IssueTokensAsync(User user, DateTime now, CancellationToken cancellationToken)
    {
        var roles       = await _unitOfWork.Users.GetRoleNamesAsync(user.Id, cancellationToken);
        var permissions = await _unitOfWork.Users.GetPermissionNamesAsync(user.Id, cancellationToken);

        var accessToken   = _tokenService.CreateAccessToken(user, roles, permissions);
        var refreshValue  = _tokenService.CreateRefreshToken();
        var refreshExpiry = now.AddDays(_tokenService.RefreshTokenLifetimeDays);

        await _unitOfWork.RefreshTokens.AddAsync(new RefreshToken
        {
            UserId      = user.Id,
            Token       = refreshValue,
            CreatedAt   = now,
            CreatedByIp = _currentUser.IpAddress,
            ExpiresAt   = refreshExpiry
        }, cancellationToken);

        return new AuthResponse
        {
            AccessToken              = accessToken.Value,
            ExpiresAtUtc             = accessToken.ExpiresAtUtc,
            RefreshToken             = refreshValue,
            RefreshTokenExpiresAtUtc = refreshExpiry,
            User                     = ToCurrentUserDto(user, roles, permissions)
        };
    }

    private static CurrentUserDto ToCurrentUserDto(User user, IReadOnlyList<string> roles, IReadOnlyList<string> permissions) => new()
    {
        Id           = user.Id,
        UserName     = user.UserName,
        Email        = user.Email,
        FullName     = user.FullName,
        PhoneNumber  = user.PhoneNumber,
        CreatedAtUtc = DateTime.SpecifyKind(user.CreatedAt, DateTimeKind.Utc),
        Roles        = roles.OrderBy(role => role).ToList(),
        Permissions  = permissions.OrderBy(permission => permission).ToList()
    };
}
