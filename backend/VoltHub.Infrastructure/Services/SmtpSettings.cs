namespace VoltHub.Infrastructure.Services;

public class SmtpSettings
{
    public const string SectionName = "Smtp";

    public string Host { get; set; } = "smtp.gmail.com";
    public int Port { get; set; } = 587;
    public bool EnableSsl { get; set; } = true;

    public string UserName { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;

    public string FromEmail { get; set; } = string.Empty;
    public string FromName { get; set; } = "VoltHub";

    public bool IsConfigured =>
        !string.IsNullOrWhiteSpace(UserName) && !UserName.StartsWith("PUT_", StringComparison.Ordinal) &&
        !string.IsNullOrWhiteSpace(Password) && !Password.StartsWith("PUT_", StringComparison.Ordinal);
}
