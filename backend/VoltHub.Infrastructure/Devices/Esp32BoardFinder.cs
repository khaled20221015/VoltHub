namespace VoltHub.Infrastructure.Devices;

using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

public class Esp32BoardFinder : IDisposable
{
    private static readonly TimeSpan SearchAgainAfter = TimeSpan.FromSeconds(10);
    private static readonly TimeSpan KnockTimeout     = TimeSpan.FromSeconds(2);

    private readonly Esp32Settings _settings;
    private readonly ILogger<Esp32BoardFinder> _logger;
    private readonly HttpClient _knock = new() { Timeout = KnockTimeout };
    private readonly SemaphoreSlim _searching = new(1, 1);
    private readonly Uri? _fixedAddress;

    private Uri? _address;
    private DateTime _lastSearchUtc = DateTime.MinValue;
    private bool _lastSearchFoundIt = true;

    public Esp32BoardFinder(IOptions<Esp32Settings> settings, ILogger<Esp32BoardFinder> logger)
    {
        _settings = settings.Value;
        _logger   = logger;

        if (Uri.TryCreate(_settings.BaseUrl, UriKind.Absolute, out var written))
        {
            _fixedAddress = written;
            _logger.LogInformation("ESP32 board address is fixed in appsettings.json: {Address}", written);
        }
    }

    public async Task<Uri?> GetAddressAsync(CancellationToken cancellationToken = default)
    {
        if (_fixedAddress is not null) return _fixedAddress;

        if (_address is null)
        {
            await SearchAsync(cancellationToken);
        }

        return _address;
    }

    public void BoardAnswered() => _lastSearchFoundIt = true;

    public async Task BoardDidNotAnswerAsync(Uri triedAddress, CancellationToken cancellationToken = default)
    {
        if (_fixedAddress is not null) return;
        if (_address != triedAddress) return;
        if (DateTime.UtcNow - _lastSearchUtc < SearchAgainAfter) return;

        await SearchAsync(cancellationToken);
    }

    private async Task SearchAsync(CancellationToken cancellationToken)
    {
        await _searching.WaitAsync(cancellationToken);

        try
        {
            if (DateTime.UtcNow - _lastSearchUtc < SearchAgainAfter) return;
            _lastSearchUtc = DateTime.UtcNow;

            var places = PlacesToLook();

            foreach (var place in places)
            {
                if (await AnswersAsync(place, cancellationToken))
                {
                    if (_address != place)
                    {
                        _logger.LogInformation("Found the ESP32 board at {Address}.", place);
                    }

                    _address           = place;
                    _lastSearchFoundIt = true;
                    return;
                }
            }

            if (_lastSearchFoundIt)
            {
                _logger.LogWarning(
                    "Could not find the ESP32 board. Looked at: {Places}. Is it on, and on the same WiFi as this PC?",
                    places.Count == 0 ? "nothing, this PC is on no network" : string.Join(", ", places));
            }

            _lastSearchFoundIt = false;
            _address ??= places.FirstOrDefault();
        }
        finally
        {
            _searching.Release();
        }
    }

    private List<Uri> PlacesToLook() =>
        NetworkInterface.GetAllNetworkInterfaces()
            .Where(network => network.OperationalStatus == OperationalStatus.Up
                           && network.NetworkInterfaceType is not (NetworkInterfaceType.Loopback or NetworkInterfaceType.Tunnel))
            .OrderByDescending(network => network.NetworkInterfaceType == NetworkInterfaceType.Wireless80211)
            .SelectMany(BoardAddressesOn)
            .Select(board => new Uri($"http://{board}"))
            .Distinct()
            .ToList();

    // One address per router this network card sees, worked out with the
    // network's mask (255.255.255.0 at home, 255.255.255.240 on an iPhone hotspot).
    private IEnumerable<IPAddress> BoardAddressesOn(NetworkInterface network)
    {
        var properties = network.GetIPProperties();

        var mask = properties.UnicastAddresses
            .Where(address => address.Address.AddressFamily == AddressFamily.InterNetwork)
            .Select(address => address.IPv4Mask)
            .FirstOrDefault(mask => mask is not null && !mask.Equals(IPAddress.Any))
            ?? IPAddress.Parse("255.255.255.0");

        return properties.GatewayAddresses
            .Select(gateway => gateway.Address)
            .Where(router => router.AddressFamily == AddressFamily.InterNetwork && !router.Equals(IPAddress.Any))
            .Select(router => BoardAddressFor(router, mask, _settings.BoardLastNumber));
    }

    // The same rule as useStaticAddress() in the sketch:
    //   .200 of the network      192.168.43.1 / 255.255.255.0   ->  192.168.43.200
    //   or, when the network is too small to have a .200, its last address
    //                            172.20.10.1  / 255.255.255.240 ->  172.20.10.14  (iPhone hotspot)
    public static IPAddress BoardAddressFor(IPAddress router, IPAddress mask, int lastNumber)
    {
        var r = router.GetAddressBytes();
        var m = mask.GetAddressBytes();

        var usual = new[] { r[0], r[1], r[2], (byte)lastNumber };
        var fits  = Enumerable.Range(0, 4).All(i => (usual[i] & m[i]) == (r[i] & m[i]));
        if (fits) return new IPAddress(usual);

        // Last address = the network's broadcast address minus one.
        var last = Enumerable.Range(0, 4).Select(i => (byte)((r[i] & m[i]) | (~m[i] & 0xFF))).ToArray();
        last[3]--;
        return new IPAddress(last);
    }

    private async Task<bool> AnswersAsync(Uri place, CancellationToken cancellationToken)
    {
        try
        {
            using var reply = await _knock.GetAsync(new Uri(place, "/status"), cancellationToken);

            return reply.IsSuccessStatusCode;
        }
        catch (Exception exception) when (exception is HttpRequestException or TaskCanceledException
                                          && !cancellationToken.IsCancellationRequested)
        {
            return false;
        }
    }

    public void Dispose()
    {
        _knock.Dispose();
        _searching.Dispose();
    }
}
