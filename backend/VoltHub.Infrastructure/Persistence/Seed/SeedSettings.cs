namespace VoltHub.Infrastructure.Persistence.Seed;

public class SeedSettings
{
    public const string SectionName = "Seed";

    public string AdminUserName { get; set; } = "admin";
    public string AdminEmail { get; set; } = "admin@volthub.local";
    public string AdminFullName { get; set; } = "VoltHub Administrator";
    public string AdminPassword { get; set; } = string.Empty;

    public bool DemoData { get; set; }

    public string DemoDriverPassword { get; set; } = string.Empty;

    /// <summary>
    /// How many days back the demo bookings should reach. 0 keeps the default, which is
    /// the first of the current month.
    /// </summary>
    public int DemoDaysBack { get; set; }

    /// <summary>
    /// False fills the history with the five demo.* drivers only. True brings every EV
    /// Driver in, so a real account you sign in with gets a spending history too.
    /// </summary>
    public bool DemoIncludeAllDrivers { get; set; }
}
