namespace VoltHubAPI.Authorization;

using Microsoft.AspNetCore.Authorization;

[AttributeUsage(AttributeTargets.Class | AttributeTargets.Method, AllowMultiple = true)]
public class HasPermissionAttribute : AuthorizeAttribute
{
    public HasPermissionAttribute(string permission) =>
        Policy = PermissionPolicyProvider.Prefix + permission;
}
