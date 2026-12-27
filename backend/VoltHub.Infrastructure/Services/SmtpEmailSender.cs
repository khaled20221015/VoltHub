namespace VoltHub.Infrastructure.Services;

using System.Net;
using System.Net.Mail;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using VoltHub.Application.Common.Interfaces;

public class SmtpEmailSender : IEmailSender
{
    private readonly SmtpSettings _settings;
    private readonly ILogger<SmtpEmailSender> _logger;

    public SmtpEmailSender(IOptions<SmtpSettings> settings, ILogger<SmtpEmailSender> logger)
    {
        _settings = settings.Value;
        _logger   = logger;
    }

    public async Task SendAsync(string toEmail, string subject, string htmlBody, string textBody, CancellationToken cancellationToken = default)
    {
        if (!_settings.IsConfigured)
        {
            _logger.LogWarning(
                "Smtp is not set, so this email was not sent. To {To} | {Subject}\n{Body}",
                toEmail, subject, textBody);
            return;
        }

        var from = string.IsNullOrWhiteSpace(_settings.FromEmail) ? _settings.UserName : _settings.FromEmail;

        using var message = new MailMessage
        {
            From       = new MailAddress(from, _settings.FromName),
            Subject    = subject,
            Body       = textBody,
            IsBodyHtml = false
        };

        message.To.Add(toEmail);
        message.AlternateViews.Add(AlternateView.CreateAlternateViewFromString(htmlBody, null, "text/html"));

        using var client = new SmtpClient(_settings.Host, _settings.Port)
        {
            EnableSsl             = _settings.EnableSsl,
            UseDefaultCredentials = false,
            Credentials           = new NetworkCredential(_settings.UserName, _settings.Password.Replace(" ", string.Empty)),
            DeliveryMethod        = SmtpDeliveryMethod.Network
        };

        await client.SendMailAsync(message, cancellationToken);

        _logger.LogInformation("Email '{Subject}' sent to {To}.", subject, toEmail);
    }
}
