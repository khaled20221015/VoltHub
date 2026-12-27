namespace VoltHub.Domain.Constants;

public static class RoleNames
{
    public const string Admin        = "Admin";
    public const string StationOwner = "Station Owner";
    public const string EvDriver     = "EV Driver";
    public static readonly string[] All = { Admin, StationOwner, EvDriver };

    // The only roles a person can assign to themselves upon registration
    public static readonly string[] SelfServiceable = { EvDriver, StationOwner }; 

    public static readonly IReadOnlyDictionary<string, string> RenamedFrom =
        new Dictionary<string, string>
        {
            ["ADMINISTRATOR"] = Admin,
            ["TECHNICIAN"]    = StationOwner,
            ["CUSTOMER"]      = EvDriver
        };
}
