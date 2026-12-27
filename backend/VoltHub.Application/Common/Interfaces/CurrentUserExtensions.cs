namespace VoltHub.Application.Common.Interfaces;

using VoltHub.Application.Common.Exceptions;

public static class CurrentUserExtensions
{
    public static int RequireUserId(this ICurrentUserService currentUser) =>
        currentUser.UserId ?? throw new UnauthorizedException("No signed in user was found on this request.");
}
