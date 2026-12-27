namespace VoltHub.Application.Features.Auth;

using VoltHub.Application.Features.Auth.Dtos;

public interface IPasswordResetService
{
    Task SendCodeAsync(ForgotPasswordRequest request, CancellationToken cancellationToken = default);

    Task VerifyCodeAsync(VerifyResetCodeRequest request, CancellationToken cancellationToken = default);

    Task ResetPasswordAsync(ForgotPasswordResetRequest request, CancellationToken cancellationToken = default);
}
