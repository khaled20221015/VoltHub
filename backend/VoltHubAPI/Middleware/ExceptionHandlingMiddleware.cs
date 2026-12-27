namespace VoltHubAPI.Middleware;

using System.Text.Json;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Models;
using VoltHub.Domain.Exceptions;

public class ExceptionHandlingMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<ExceptionHandlingMiddleware> _logger;
    private readonly IHostEnvironment _environment;

    public ExceptionHandlingMiddleware(
        RequestDelegate next,
        ILogger<ExceptionHandlingMiddleware> logger,
        IHostEnvironment environment)
    {
        _next        = next;
        _logger      = logger;
        _environment = environment;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (Exception exception)
        {
            await WriteAsync(context, exception);
        }
    }

    private async Task WriteAsync(HttpContext context, Exception exception)
    {
        var (statusCode, message, errors) = exception switch
        {
            AppValidationException validation => (StatusCodes.Status400BadRequest, validation.Message, validation.Errors),
            UnauthorizedException unauthorized => (StatusCodes.Status401Unauthorized, unauthorized.Message, null),
            ForbiddenException forbidden      => (StatusCodes.Status403Forbidden, forbidden.Message, null),
            NotFoundException notFound        => (StatusCodes.Status404NotFound, notFound.Message, null),
            ConflictException conflict        => (StatusCodes.Status409Conflict, conflict.Message, null),
            DomainException domain            => (StatusCodes.Status400BadRequest, domain.Message, null),
            _                                 => (StatusCodes.Status500InternalServerError, "An unexpected error occurred.", (IDictionary<string, string[]>?)null)
        };

        if (statusCode == StatusCodes.Status500InternalServerError)
        {
            _logger.LogError(exception, "Unhandled exception on {Method} {Path}.", context.Request.Method, context.Request.Path);

            if (_environment.IsDevelopment())
            {
                message = exception.Message;
            }
        }

        var response = ApiResponse<object>.Fail(message, errors);

        context.Response.Clear();
        context.Response.StatusCode  = statusCode;
        context.Response.ContentType = "application/json";

        await context.Response.WriteAsync(JsonSerializer.Serialize(response, new JsonSerializerOptions
        {
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase
        }));
    }
}
