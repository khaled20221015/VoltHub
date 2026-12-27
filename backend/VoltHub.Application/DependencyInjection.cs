namespace VoltHub.Application;

using Microsoft.Extensions.DependencyInjection;
using VoltHub.Application.Features.Auth;
using VoltHub.Application.Features.Bookings;
using VoltHub.Application.Features.Chargers;
using VoltHub.Application.Features.Charging;
using VoltHub.Application.Features.Device;
using VoltHub.Application.Features.Drivers;
using VoltHub.Application.Features.Owners;
using VoltHub.Application.Features.Permissions;
using VoltHub.Application.Features.Ratings;
using VoltHub.Application.Features.Roles;
using VoltHub.Application.Features.Users;
using VoltHub.Application.Features.Wallets;


public static class DependencyInjection
{
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<IPasswordResetService, PasswordResetService>();
        services.AddScoped<IUserService, UserService>();
        services.AddScoped<IRoleService, RoleService>();
        services.AddScoped<IPermissionService, PermissionService>();
        services.AddScoped<IDeviceService, DeviceService>();
        services.AddScoped<IKeypadCodeService, KeypadCodeService>();
        services.AddScoped<IChargerService, ChargerService>();
        services.AddScoped<IWalletService, WalletService>();
        services.AddScoped<IBookingService, BookingService>();
        services.AddScoped<IOwnerService, OwnerService>();
        services.AddScoped<IDriverService, DriverService>();
        services.AddScoped<IChargingService, ChargingService>();
        services.AddScoped<IChargingMeterService, ChargingMeterService>();
        services.AddScoped<IRatingService, RatingService>();

        services.AddSingleton<ChargingBoardState>();

        return services;
    }
}
