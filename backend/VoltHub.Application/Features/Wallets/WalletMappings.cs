namespace VoltHub.Application.Features.Wallets;

using VoltHub.Application.Features.Wallets.Dtos;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;

public static class WalletMappings
{
    public static WalletDto ToDto(this Wallet wallet) => new()
    {
        Balance      = wallet.Balance,
        Transactions = wallet.Payments
            .OrderByDescending(payment => payment.CreatedAt)
            .ThenByDescending(payment => payment.Id)
            .Select(payment => payment.ToDto())
            .ToList()
    };

    public static WalletTransactionDto ToDto(this Payment payment) => new()
    {
        Id        = payment.Id,
        Amount    = payment.IsCredit ? payment.Amount : -payment.Amount,
        Method    = payment.Method,
        Status    = payment.Status.ToString(),
        CardLast4 = payment.Method == PaymentMethods.Card ? payment.Reference : null,
        BookingId = payment.BookingId,
        Description = Describe(payment),

        CreatedAtUtc = DateTime.SpecifyKind(payment.CreatedAt, DateTimeKind.Utc)
    };

    private static string Describe(Payment payment)
    {
        var where = payment.Booking?.Charger?.Name is { Length: > 0 } name ? $" at {name}" : string.Empty;

        return payment.Method switch
        {
            PaymentMethods.Welcome => "Welcome credit for a new driver",
            PaymentMethods.Card    => payment.Reference is { Length: > 0 } last4
                ? $"Top up from card •••• {last4}"
                : "Top up from card",
            PaymentMethods.Refund  => payment.Booking is { } refunded
                ? refunded.UsedMinutes == 0
                    ? $"Booking #{refunded.Id}{where} cancelled before it started: charging refunded, fee kept"
                    : $"Refund for booking #{refunded.Id}{where}: cancelled after {refunded.UsedMinutes} min, fee kept"
                : "Refund",
            PaymentMethods.Wallet  => payment.Booking is { } paid
                ? $"Booking #{paid.Id}{where}, {paid.DurationMinutes} min incl. {paid.BookingFee:0.00} fee"
                : "Paid from wallet",
            PaymentMethods.Commission => payment.Booking is { } fee
                ? $"Booking fee from booking #{fee.Id}{where}"
                : "Booking fee",
            PaymentMethods.Payout => payment.Booking is { } earned
                ? earned.Status == Domain.Enums.BookingStatus.Cancelled
                    ? $"Charging revenue from booking #{earned.Id}{where}: {earned.UsedMinutes} of {earned.DurationMinutes} min used before it was cancelled"
                    : $"Charging revenue from booking #{earned.Id}{where}: {earned.DurationMinutes} min completed"
                : "Charging revenue",
            PaymentMethods.Withdrawal => "Weekly transfer of your earnings to your bank account",
            _ => payment.Method
        };
    }
}
