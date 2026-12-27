namespace VoltHub.Application.Features.Device;

using System.Text.Json;
using Microsoft.Extensions.Logging;
using VoltHub.Application.Common.Exceptions;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Application.Common.Interfaces.Persistence;
using VoltHub.Application.Features.Device.Dtos;
using VoltHub.Domain.Entities;

public class DeviceService : IDeviceService
{
    private readonly IDeviceClient _device;
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICurrentUserService _currentUser;
    private readonly IDateTimeProvider _clock;
    private readonly ILogger<DeviceService> _logger;

    public DeviceService(
        IDeviceClient device,
        IUnitOfWork unitOfWork,
        ICurrentUserService currentUser,
        IDateTimeProvider clock,
        ILogger<DeviceService> logger)
    {
        _device      = device;
        _unitOfWork  = unitOfWork;
        _currentUser = currentUser;
        _clock       = clock;
        _logger      = logger;
    }

    public async Task<IReadOnlyList<LedDto>> GetLedsAsync(CancellationToken cancellationToken = default)
    {
        var leds = await _unitOfWork.Leds.GetAllAsync(cancellationToken);

        return leds
            .Select(led => new LedDto
            {
                Id          = led.Id,
                Name        = led.Name,
                BayId       = led.ChargingBayId,
                BayLabel    = led.Bay.Label,
                ChargerId   = led.Bay.ChargerId,
                ChargerName = led.Bay.Charger.Name
            })
            .ToList();
    }

    public async Task<DeviceReplyDto> ChangeLedAsync(ChangeLedRequest request, CancellationToken cancellationToken = default)
    {
        var led = await FindLedAsync(request.Led, cancellationToken);

        _logger.LogInformation(
            "User {UserName} switching {Led} LED ({Bay} at {Charger}) {State}.",
            _currentUser.UserName, led.Name, led.Bay.Label, led.Bay.Charger.Name, request.On ? "on" : "off");

        return ToDto(await _device.ChangeLedAsync(led.Name, request.On, cancellationToken));
    }

    public async Task<DeviceReplyDto> GetLedStatusAsync(string led, CancellationToken cancellationToken = default)
    {
        var known = await FindLedAsync(led, cancellationToken);

        return ToDto(await _device.GetLedStatusAsync(known.Name, cancellationToken));
    }

    public async Task<DeviceReplyDto> GetAllStatusAsync(CancellationToken cancellationToken = default) =>
        ToDto(await _device.GetAllStatusAsync(cancellationToken));

    public async Task<ChargingNotificationsDto> GetNotificationsAsync(CancellationToken cancellationToken = default)
    {
        var reply = await _device.GetNotificationsAsync(cancellationToken);

        var dto = new ChargingNotificationsDto
        {
            Online          = reply.Reachable,
            BoardStatusCode = reply.StatusCode,
            RequestedAtUtc  = _clock.UtcNow,
            RequestedBy     = _currentUser.UserName ?? "unknown"
        };

        if (!reply.Reachable) return dto;

        try
        {
            var parsed = JsonSerializer.Deserialize<BoardNotifications>(reply.Body, JsonOptions);

            dto.Notifications = parsed?.Notifications ?? new List<ChargingNotificationDto>();
        }
        catch (JsonException exception)
        {
            _logger.LogWarning(exception, "The board sent notifications that could not be read: {Body}", reply.Body);
        }

        return dto;
    }

    private static readonly JsonSerializerOptions JsonOptions = new() { PropertyNameCaseInsensitive = true };

    private sealed class BoardNotifications
    {
        public List<ChargingNotificationDto> Notifications { get; set; } = new();
    }

    private async Task<Led> FindLedAsync(string name, CancellationToken cancellationToken)
    {
        var led = await _unitOfWork.Leds.GetByNameAsync(name, cancellationToken);

        if (led is not null)
        {
            return led;
        }

        var known = (await _unitOfWork.Leds.GetAllAsync(cancellationToken))
            .Select(existing => existing.Name)
            .ToList();

        throw new NotFoundException(known.Count == 0
            ? $"There is no LED called '{name}': the Leds table is empty."
            : $"There is no LED called '{name}'. The Leds table has: {string.Join(", ", known)}.");
    }

    private DeviceReplyDto ToDto(DeviceReply reply) => new()
    {
        Online          = reply.Reachable,
        BoardStatusCode = reply.StatusCode,
        Body            = reply.Body,
        RequestedAtUtc  = _clock.UtcNow,
        RequestedBy     = _currentUser.UserName ?? "unknown"
    };
}
