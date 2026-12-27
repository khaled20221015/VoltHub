namespace VoltHub.Infrastructure;

using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Infrastructure.Devices;
using VoltHub.Infrastructure.Identity;
using VoltHub.Infrastructure.Persistence;
using VoltHub.Infrastructure.Persistence.Seed;
using VoltHub.Infrastructure.Services;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        services.Configure<JwtSettings>(configuration.GetSection(JwtSettings.SectionName));
        services.Configure<SeedSettings>(configuration.GetSection(SeedSettings.SectionName));
        services.Configure<Esp32Settings>(configuration.GetSection(Esp32Settings.SectionName));
        services.Configure<SmtpSettings>(configuration.GetSection(SmtpSettings.SectionName));

        services.AddDbContext<VoltHubDbContext>(options =>
            options.UseSqlServer(
                configuration.GetConnectionString("VoltHubConnection"),
                sql => sql.MigrationsAssembly(typeof(VoltHubDbContext).Assembly.FullName)));

        services.AddScoped<IUnitOfWork, UnitOfWork>();

        services.AddSingleton<IDateTimeProvider, DateTimeProvider>();
        services.AddSingleton<IPasswordHasher, Pbkdf2PasswordHasher>();
        services.AddScoped<ITokenService, JwtTokenService>();
        services.AddScoped<IEmailSender, SmtpEmailSender>();

        var esp32 = configuration.GetSection(Esp32Settings.SectionName).Get<Esp32Settings>() ?? new Esp32Settings();

        services.AddSingleton<Esp32BoardFinder>();

        services.AddHttpClient<IDeviceClient, Esp32DeviceClient>(client =>
        {
            client.Timeout = TimeSpan.FromSeconds(esp32.TimeoutSeconds);
        });

        services.AddScoped<DatabaseSeeder>();
        services.AddScoped<DemoDataSeeder>();

        return services;
    }
}
