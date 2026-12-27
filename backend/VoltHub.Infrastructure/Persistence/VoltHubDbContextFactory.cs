namespace VoltHub.Infrastructure.Persistence;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;
using Microsoft.Extensions.Configuration;

public class VoltHubDbContextFactory : IDesignTimeDbContextFactory<VoltHubDbContext>
{
    public VoltHubDbContext CreateDbContext(string[] args)
    {
        var apiProjectPath = Path.Combine(Directory.GetCurrentDirectory(), "..", "VoltHubAPI");

        var configuration = new ConfigurationBuilder()
            .SetBasePath(Path.GetFullPath(apiProjectPath))
            .AddJsonFile("appsettings.json", optional: false)
            .AddJsonFile("appsettings.Development.json", optional: true)
            .AddEnvironmentVariables()
            .Build();

        var options = new DbContextOptionsBuilder<VoltHubDbContext>()
            .UseSqlServer(
                configuration.GetConnectionString("VoltHubConnection"),
                sql => sql.MigrationsAssembly(typeof(VoltHubDbContext).Assembly.FullName))
            .Options;

        return new VoltHubDbContext(options);
    }
}
