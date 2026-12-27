namespace VoltHub.Application.Features.Device.Dtos;

public class ChargingNotificationsDto
{
    public bool Online { get; set; }

    public int BoardStatusCode { get; set; }

    public DateTime RequestedAtUtc { get; set; }

    public string RequestedBy { get; set; } = string.Empty;

    public List<ChargingNotificationDto> Notifications { get; set; } = new();
}

public class ChargingNotificationDto
{
    public string Led { get; set; } = string.Empty;

    public bool On { get; set; }

    public bool ChargingState { get; set; }

    public string Message { get; set; } = string.Empty;
}
