namespace VoltHub.Infrastructure.Persistence.Repositories;

using Microsoft.EntityFrameworkCore;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Domain.Entities;

public class PermissionRepository : IPermissionRepository
{
    private readonly VoltHubDbContext _context;

    public PermissionRepository(VoltHubDbContext context) => _context = context;

    public async Task<IReadOnlyList<Permission>> GetAllAsync(CancellationToken cancellationToken = default) =>
        await _context.Permissions
            .AsNoTracking()
            .OrderBy(permission => permission.Group)
            .ThenBy(permission => permission.Name)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<Permission>> GetByNamesAsync(IEnumerable<string> names, CancellationToken cancellationToken = default)
    {
        var wanted = names.ToList();

        return await _context.Permissions
            .AsNoTracking()
            .Where(permission => wanted.Contains(permission.Name))
            .ToListAsync(cancellationToken);
    }
}
