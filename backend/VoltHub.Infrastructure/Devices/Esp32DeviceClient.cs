namespace VoltHub.Infrastructure.Devices;

using Microsoft.Extensions.Logging;
using VoltHub.Application.Common.Interfaces;

public class Esp32DeviceClient : IDeviceClient
{
    private readonly HttpClient _http;
    private readonly Esp32BoardFinder _finder;
    private readonly ILogger<Esp32DeviceClient> _logger;

    public Esp32DeviceClient(HttpClient http, Esp32BoardFinder finder, ILogger<Esp32DeviceClient> logger)
    {
        _http   = http;
        _finder = finder;
        _logger = logger;
    }

    public Task<DeviceReply> GetLedStatusAsync(string led, CancellationToken cancellationToken = default) =>
        SendAsync(board => _http.GetAsync(new Uri(board, $"/{Uri.EscapeDataString(led)}/status"), cancellationToken),
                  cancellationToken);

    public Task<DeviceReply> GetAllStatusAsync(CancellationToken cancellationToken = default) =>
        SendAsync(board => _http.GetAsync(new Uri(board, "/status"), cancellationToken), cancellationToken);

    public Task<DeviceReply> GetNotificationsAsync(CancellationToken cancellationToken = default) =>
        SendAsync(board => _http.GetAsync(new Uri(board, "/notifications"), cancellationToken), cancellationToken,
                  logFailure: false);

    public Task<DeviceReply> ChangeLedAsync(string led, bool on, CancellationToken cancellationToken = default)
    {
        var body = new FormUrlEncodedContent(new Dictionary<string, string>
        {
            ["led"]    = led,
            ["status"] = on ? "on" : "off"
        });

        return SendAsync(board => _http.PostAsync(new Uri(board, "/led"), body, cancellationToken), cancellationToken);
    }

    public Task<DeviceReply> SetCodesAsync(IReadOnlyDictionary<string, string> codes, CancellationToken cancellationToken = default)
    {
        var body = new FormUrlEncodedContent(codes);

        return SendAsync(board => _http.PostAsync(new Uri(board, "/codes"), body, cancellationToken), cancellationToken,
                         logFailure: false);
    }

    private async Task<DeviceReply> SendAsync(
        Func<Uri, Task<HttpResponseMessage>> send,
        CancellationToken cancellationToken,
        bool logFailure = true)
    {
        var board = await _finder.GetAddressAsync(cancellationToken);

        if (board is null)
        {
            return NotReachable;
        }

        try
        {
            using var response = await send(board);

            _finder.BoardAnswered();

            return new DeviceReply(true, (int)response.StatusCode, await response.Content.ReadAsStringAsync());
        }
        catch (Exception exception) when (exception is HttpRequestException or TaskCanceledException)
        {
            if (logFailure)
            {
                _logger.LogWarning(exception, "ESP32 board at {Address} did not answer.", board);
            }

            if (!cancellationToken.IsCancellationRequested)
            {
                await _finder.BoardDidNotAnswerAsync(board, cancellationToken);
            }

            return NotReachable;
        }
    }

    private static DeviceReply NotReachable => new(false, 503, "The ESP32 board is not reachable.");
}
