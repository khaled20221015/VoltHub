namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Application.Common.Models;
using VoltHub.Application.Features.Users.Dtos;
using VoltHub.Domain.Entities;

public interface IUserRepository
{
    Task<PagedResult<User>> GetPagedAsync(UserFilter filter, CancellationToken cancellationToken = default);

    Task<User?> GetByIdAsync(int id, bool includeRoles = false, CancellationToken cancellationToken = default);

    Task<User?> GetByUserNameOrEmailAsync(string userNameOrEmail, CancellationToken cancellationToken = default);

    Task<User?> GetByEmailAsync(string email, CancellationToken cancellationToken = default);

    Task<bool> UserNameExistsAsync(string userName, int? excludeUserId = null, CancellationToken cancellationToken = default);

    Task<bool> EmailExistsAsync(string email, int? excludeUserId = null, CancellationToken cancellationToken = default);

   
    Task<int?> GetPlatformAdminIdAsync(CancellationToken cancellationToken = default);

    Task<IReadOnlyList<string>> GetRoleNamesAsync(int userId, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<string>> GetPermissionNamesAsync(int userId, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<int>> GetExistingRoleIdsAsync(IEnumerable<int> roleIds, CancellationToken cancellationToken = default);

    Task ReplaceRolesAsync(int userId, IEnumerable<int> roleIds, CancellationToken cancellationToken = default);

    Task AddAsync(User user, CancellationToken cancellationToken = default);

    void Update(User user);
}
