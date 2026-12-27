using System.IdentityModel.Tokens.Jwt;
using System.Text;
using System.Text.Json.Serialization;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.Tokens;
using VoltHub.Application;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Models;
using VoltHub.Application.Common.Security;
using VoltHub.Infrastructure;
using VoltHub.Infrastructure.Identity;
using VoltHub.Infrastructure.Persistence.Seed;
using VoltHubAPI.Authorization;
using VoltHubAPI.Middleware;
using VoltHubAPI.Services;
using VoltHubAPI.Swagger;

var builder = WebApplication.CreateBuilder(args);

JwtSecurityTokenHandler.DefaultMapInboundClaims = false;

// ---------------------------------------------------------------------------
// Services: the application and infrastructure layers, plus the three background workers
// ---------------------------------------------------------------------------
builder.Services.AddApplication();
builder.Services.AddInfrastructure(builder.Configuration);

builder.Services.AddHttpContextAccessor();
builder.Services.AddScoped<ICurrentUserService, CurrentUserService>();

builder.Services.AddHostedService<BookingSettlementWorker>();

builder.Services.AddHostedService<KeypadCodeWorker>();

builder.Services.AddHostedService<ChargingMeterWorker>();

// ---------------------------------------------------------------------------
// Authentication: checking the JWT bearer token that arrives with a request
// ---------------------------------------------------------------------------
var jwt = builder.Configuration.GetSection(JwtSettings.SectionName).Get<JwtSettings>()
          ?? throw new InvalidOperationException("The Jwt section is missing from configuration.");

if (string.IsNullOrWhiteSpace(jwt.Key) || jwt.Key.Length < 32)
{
    throw new InvalidOperationException("Jwt:Key must be set and at least 32 characters long.");
}

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer           = true,
            ValidIssuer              = jwt.Issuer,
            ValidateAudience         = true,
            ValidAudience            = jwt.Audience,
            ValidateIssuerSigningKey = true,
            IssuerSigningKey         = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.Key)),
            ValidateLifetime         = true,

            ClockSkew                = TimeSpan.Zero,

            NameClaimType            = VoltHubClaims.UserName,
            RoleClaimType            = VoltHubClaims.Role
        };
    });

// ---------------------------------------------------------------------------
// Authorization: turning a [HasPermission] attribute into a policy at run time
// ---------------------------------------------------------------------------
builder.Services.AddSingleton<IAuthorizationPolicyProvider, PermissionPolicyProvider>();
builder.Services.AddSingleton<IAuthorizationHandler, PermissionAuthorizationHandler>();

builder.Services.AddAuthorization(options =>
{
    options.FallbackPolicy = new AuthorizationPolicyBuilder()
        .RequireAuthenticatedUser()
        .Build();
});

// ---------------------------------------------------------------------------
// Controllers, JSON settings and the Swagger page
// ---------------------------------------------------------------------------
builder.Services
    .AddControllers()
    .AddJsonOptions(options =>
    {
        options.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter());
    })
    .ConfigureApiBehaviorOptions(options =>
    {
        options.InvalidModelStateResponseFactory = context =>
        {
            var errors = context.ModelState
                .Where(entry => entry.Value?.Errors.Count > 0)
                .ToDictionary(
                    entry => entry.Key,
                    entry => entry.Value!.Errors.Select(error => error.ErrorMessage).ToArray());

            return new BadRequestObjectResult(
                ApiResponse<object>.Fail("One or more validation errors occurred.", errors));
        };
    });

builder.Services.AddVoltHubSwagger();

const string FlutterCorsPolicy = "VoltHubClients";

builder.Services.AddCors(options =>
    options.AddPolicy(FlutterCorsPolicy, policy => policy
        .AllowAnyOrigin()
        .AllowAnyHeader()
        .AllowAnyMethod()));

var app = builder.Build();

// ---------------------------------------------------------------------------
// The request pipeline, in the order a request passes through it
// ---------------------------------------------------------------------------
app.UseMiddleware<ExceptionHandlingMiddleware>();

app.UseSwagger();
app.UseSwaggerUI(options =>
{
    options.SwaggerEndpoint("/swagger/v1/swagger.json", "VoltHub API v1");
    options.DocumentTitle = "VoltHub API";
});

app.UseCors(FlutterCorsPolicy);

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

using (var scope = app.Services.CreateScope())
{
    var seeder = scope.ServiceProvider.GetRequiredService<DatabaseSeeder>();

    await seeder.RunAsync();

    await scope.ServiceProvider.GetRequiredService<DemoDataSeeder>().RunAsync();
}

app.Run();
