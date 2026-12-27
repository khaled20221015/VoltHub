namespace VoltHub.Application.Features.Auth;

using System.Security.Cryptography;
using Microsoft.Extensions.Logging;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Auth.Dtos;
using VoltHub.Domain.Entities;

public class PasswordResetService : IPasswordResetService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IEmailSender _emailSender;
    private readonly ICurrentUserService _currentUser;
    private readonly IDateTimeProvider _clock;
    private readonly ILogger<PasswordResetService> _logger;

    public PasswordResetService(
        IUnitOfWork unitOfWork,
        IPasswordHasher passwordHasher,
        IEmailSender emailSender,
        ICurrentUserService currentUser,
        IDateTimeProvider clock,
        ILogger<PasswordResetService> logger)
    {
        _unitOfWork     = unitOfWork;
        _passwordHasher = passwordHasher;
        _emailSender    = emailSender;
        _currentUser    = currentUser;
        _clock          = clock;
        _logger         = logger;
    }

    public async Task SendCodeAsync(ForgotPasswordRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _unitOfWork.Users.GetByEmailAsync(request.Email, cancellationToken);

        if (user is null)
        {
            _logger.LogInformation("Password reset asked for an email that has no account.");
            return;
        }

        var now = _clock.UtcNow;

        var latest = await _unitOfWork.PasswordResetCodes.GetLatestForUserAsync(user.Id, cancellationToken);

        if (latest is not null && now < latest.CreatedAt.AddSeconds(PasswordResetCode.ResendCooldownSeconds))
        {
            return;
        }

        var code = RandomNumberGenerator.GetInt32(0, 1_000_000).ToString("D6");

        try
        {
            await _emailSender.SendAsync(
                user.Email,
                "Your VoltHub password reset code",
                BuildHtmlBody(user.FullName, code),
                BuildTextBody(user.FullName, code),
                cancellationToken);
        }
        catch (Exception exception) when (exception is not OperationCanceledException)
        {
            _logger.LogError(exception, "Could not email a password reset code to user {UserId}.", user.Id);

            throw new ConflictException("We could not send the email right now. Please try again in a minute.");
        }

        await _unitOfWork.PasswordResetCodes.RetireAllForUserAsync(user.Id, now, cancellationToken);

        await _unitOfWork.PasswordResetCodes.AddAsync(new PasswordResetCode
        {
            UserId    = user.Id,
            CodeHash  = _passwordHasher.Hash(code),
            CreatedAt = now,
            ExpiresAt = now.AddMinutes(PasswordResetCode.LifetimeMinutes)
        }, cancellationToken);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("Password reset code emailed to user {UserId}.", user.Id);
    }

    public async Task VerifyCodeAsync(VerifyResetCodeRequest request, CancellationToken cancellationToken = default)
    {
        await CheckCodeAsync(request.Email, request.Code, cancellationToken);
    }

    public async Task ResetPasswordAsync(ForgotPasswordResetRequest request, CancellationToken cancellationToken = default)
    {
        var (user, resetCode) = await CheckCodeAsync(request.Email, request.Code, cancellationToken);

        var now = _clock.UtcNow;

        user.PasswordHash = _passwordHasher.Hash(request.NewPassword);
        _unitOfWork.Users.Update(user);

        resetCode.UsedAt = now;
        _unitOfWork.PasswordResetCodes.Update(resetCode);

        await _unitOfWork.RefreshTokens.RevokeAllForUserAsync(user.Id, now, _currentUser.IpAddress, cancellationToken);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("User {UserId} reset their password with an emailed code.", user.Id);
    }

    private async Task<(User User, PasswordResetCode Code)> CheckCodeAsync(
        string email,
        string code,
        CancellationToken cancellationToken)
    {
        var now = _clock.UtcNow;

        var user   = await _unitOfWork.Users.GetByEmailAsync(email, cancellationToken);
        var latest = user is null
            ? null
            : await _unitOfWork.PasswordResetCodes.GetLatestForUserAsync(user.Id, cancellationToken);

        if (user is null || latest is null || !latest.IsActive(now))
        {
            throw CodeError("This code has expired or was already used. Ask for a new one.");
        }

        if (!_passwordHasher.Verify(code.Trim(), latest.CodeHash))
        {
            latest.Attempts++;
            _unitOfWork.PasswordResetCodes.Update(latest);
            await _unitOfWork.SaveChangesAsync(cancellationToken);

            var left = PasswordResetCode.MaxAttempts - latest.Attempts;

            throw CodeError(left > 0
                ? $"That code is not right. {left} {(left == 1 ? "try" : "tries")} left."
                : "Too many wrong tries. Ask for a new code.");
        }

        return (user, latest);
    }

    private static AppValidationException CodeError(string message) =>
        new(new Dictionary<string, string[]> { [nameof(VerifyResetCodeRequest.Code)] = new[] { message } });

    private static string BuildTextBody(string fullName, string code) =>
        $"Hello {fullName},\n\n" +
        $"Your VoltHub password reset code is: {code}\n\n" +
        $"It works for {PasswordResetCode.LifetimeMinutes} minutes. " +
        "If you did not ask for it, ignore this email and your password stays the same.";

    private static string BuildHtmlBody(string fullName, string code)
    {
        var name = System.Net.WebUtility.HtmlEncode(fullName);

        return $"""
            <div style="font-family:Segoe UI,Arial,sans-serif;max-width:460px;margin:auto;padding:24px;color:#1f2933">
              <h2 style="margin:0 0 12px">VoltHub</h2>
              <p>Hello {name},</p>
              <p>Use this code to set a new password:</p>
              <p style="font-size:32px;font-weight:700;letter-spacing:8px;margin:18px 0">{code}</p>
              <p>It works for {PasswordResetCode.LifetimeMinutes} minutes.</p>
              <p style="color:#6b7280;font-size:13px">If you did not ask for it, ignore this email and your password stays the same.</p>
            </div>
            """;
    }
}
