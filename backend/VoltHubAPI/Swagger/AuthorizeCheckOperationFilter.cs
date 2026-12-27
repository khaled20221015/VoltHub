namespace VoltHubAPI.Swagger;

using Microsoft.AspNetCore.Authorization;
using Microsoft.OpenApi.Models;
using Swashbuckle.AspNetCore.SwaggerGen;
using VoltHubAPI.Authorization;

/// <summary>
/// Runs over every endpoint while the Swagger page is being built, and marks the ones that
/// need a token.
/// </summary>
/// <remarks>
/// It reads the attributes already on the code rather than keeping a list of its own: an
/// endpoint with [AllowAnonymous] is left alone, and for every other one it draws the padlock,
/// adds the 401 and 403 answers, and prints which permission the [HasPermission] attribute
/// asks for. Add an endpoint and the page describes it correctly without being told.
/// </remarks>
public class AuthorizeCheckOperationFilter : IOperationFilter
{
    private const string SchemeName = "Bearer";

    /// <summary>Called once per endpoint by Swashbuckle.</summary>
    public void Apply(OpenApiOperation operation, OperationFilterContext context)
    {
        var metadata = context.MethodInfo.DeclaringType is null
            ? Array.Empty<object>()
            : context.MethodInfo.DeclaringType.GetCustomAttributes(true)
                .Concat(context.MethodInfo.GetCustomAttributes(true))
                .ToArray();

        if (metadata.OfType<AllowAnonymousAttribute>().Any())
        {
            return;
        }

        var permissions = metadata
            .OfType<HasPermissionAttribute>()
            .Select(attribute => attribute.Policy!.Replace(PermissionPolicyProvider.Prefix, string.Empty))
            .Distinct()
            .ToList();

        if (permissions.Count > 0)
        {
            operation.Description = string.Join(
                "<br/><br/>",
                new[] { operation.Description, $"<b>Requires permission:</b> {string.Join(", ", permissions)}" }
                    .Where(part => !string.IsNullOrWhiteSpace(part)));
        }

        operation.Responses.TryAdd("401", new OpenApiResponse { Description = "No token, or the token has expired." });
        operation.Responses.TryAdd("403", new OpenApiResponse { Description = "Signed in, but missing the permission above." });

        operation.Security.Add(new OpenApiSecurityRequirement
        {
            [new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = SchemeName }
            }] = Array.Empty<string>()
        });
    }
}
