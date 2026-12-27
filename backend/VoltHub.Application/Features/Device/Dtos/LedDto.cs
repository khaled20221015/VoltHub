namespace VoltHub.Application.Features.Device.Dtos;

public class LedDto
{
    public int Id { get; set; }

    public string Name { get; set; } = string.Empty;

    public int BayId { get; set; }
    public string BayLabel { get; set; } = string.Empty;

    public int ChargerId { get; set; }
    public string ChargerName { get; set; } = string.Empty;
}
