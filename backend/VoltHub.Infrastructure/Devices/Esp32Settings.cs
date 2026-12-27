namespace VoltHub.Infrastructure.Devices;

public class Esp32Settings
{
    public const string SectionName = "Esp32";

    public string BaseUrl { get; set; } = "auto";

    public int BoardLastNumber { get; set; } = 200;

    public int TimeoutSeconds { get; set; } = 5;
}
