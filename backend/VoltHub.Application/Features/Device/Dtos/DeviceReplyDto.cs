namespace VoltHub.Application.Features.Device.Dtos;

public class DeviceReplyDto
{
    public bool Online { get; set; }
    public int BoardStatusCode { get; set; }
    public string Body { get; set; } = string.Empty;
    public DateTime RequestedAtUtc { get; set; }
    public string RequestedBy { get; set; } = string.Empty;
}
