namespace VoltHub.Application.Features.Wallets.Dtos;

using VoltHub.Domain.Constants;

public class WalletDto
{
    public decimal Balance { get; set; }

    public string Currency { get; set; } = BookingPolicy.Currency;

    public List<WalletTransactionDto> Transactions { get; set; } = new();
}

public class WalletTransactionDto
{
    public int Id { get; set; }

    public decimal Amount { get; set; }

    public string Method { get; set; } = string.Empty;

    public string Status { get; set; } = string.Empty;

    public string? CardLast4 { get; set; }

    public int? BookingId { get; set; }

    public string Description { get; set; } = string.Empty;

    public DateTime CreatedAtUtc { get; set; }
}
