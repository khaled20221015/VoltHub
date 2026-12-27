namespace VoltHub.Application.Features.Bookings.Dtos;

using System.ComponentModel.DataAnnotations;

public class CreateBookingRequest
{
    [Range(1, int.MaxValue)]
    public int BayId { get; set; }

    [Required]
    public DateTime StartAt { get; set; }

    [Required]
    public DateTime EndAt { get; set; }
}
