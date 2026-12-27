namespace VoltHub.Application.Features.Users;

using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Users.Dtos;

public interface IUserService
{
    Task<PagedResult<UserDto>> GetPagedAsync(UserFilter filter, CancellationToken cancellationToken = default);

    Task<UserDto> GetByIdAsync(int id, CancellationToken cancellationToken = default);

    Task<UserDto> CreateAsync(CreateUserRequest request, CancellationToken cancellationToken = default);

    Task<UserDto> UpdateAsync(int id, UpdateUserRequest request, CancellationToken cancellationToken = default);

    Task DeleteAsync(int id, CancellationToken cancellationToken = default);

    Task<UserDto> AssignRolesAsync(int id, AssignRolesRequest request, CancellationToken cancellationToken = default);

    Task ResetPasswordAsync(int id, ResetPasswordRequest request, CancellationToken cancellationToken = default);
}
