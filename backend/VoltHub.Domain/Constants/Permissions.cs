namespace VoltHub.Domain.Constants;

using System.Reflection;


public static class Permissions
{
    public static class Users
    {
        public const string View   = "Users.View";
        public const string Create = "Users.Create";
        public const string Update = "Users.Update";
        public const string Delete = "Users.Delete";
        public const string ManageRoles = "Users.ManageRoles";
    }

    public static class Roles
    {
        public const string View   = "Roles.View";
        public const string Create = "Roles.Create";
        public const string Update = "Roles.Update";
        public const string Delete = "Roles.Delete";
        public const string ManagePermissions = "Roles.ManagePermissions";
    }

    public static class PermissionsCatalog
    {
        public const string View = "Permissions.View";
    }

    public static class Chargers
    {
        public const string View   = "Chargers.View";
        public const string Create = "Chargers.Create";
        public const string Approve = "Chargers.Approve";
    }

    public static class Bookings
    {
        public const string View   = "Bookings.View";
        public const string Create = "Bookings.Create";
        public const string Cancel = "Bookings.Cancel";
    }

    public static class Wallet
    {
        public const string View  = "Wallet.View";
        public const string TopUp = "Wallet.TopUp";
    }

    public static class Device
    {
        public const string View    = "Device.View";
        public const string Control = "Device.Control";
    }
    public static IReadOnlyList<string> All { get; } = typeof(Permissions)
        .GetNestedTypes(BindingFlags.Public | BindingFlags.Static)
        .SelectMany(group => group.GetFields(BindingFlags.Public | BindingFlags.Static | BindingFlags.FlattenHierarchy))
        .Where(field => field.IsLiteral && !field.IsInitOnly && field.FieldType == typeof(string))
        .Select(field => (string)field.GetRawConstantValue()!)
        .OrderBy(name => name)
        .ToList();

    public static string GroupOf(string permission)
    {
        var dot = permission.IndexOf('.');

        return dot > 0 ? permission[..dot] : permission;
    }
}
