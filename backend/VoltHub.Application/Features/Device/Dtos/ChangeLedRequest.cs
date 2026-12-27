namespace VoltHub.Application.Features.Device.Dtos;

using System.ComponentModel.DataAnnotations;

public class ChangeLedRequest
{
    [Required]
    public string Led { get; set; } = string.Empty;

    [Required]
    public bool On { get; set; }
}
