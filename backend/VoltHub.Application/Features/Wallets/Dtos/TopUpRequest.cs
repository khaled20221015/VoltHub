namespace VoltHub.Application.Features.Wallets.Dtos;

using System.ComponentModel.DataAnnotations;

public class TopUpRequest
{
    [Range(0.01, 1000)]
    public decimal Amount { get; set; }

    [RegularExpression(@"^\d{4}$", ErrorMessage = "Send the last four digits of the card.")]
    public string? CardLast4 { get; set; }
}
