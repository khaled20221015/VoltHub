namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Enums;


public class Payment : AuditableEntity
{
    public decimal Amount { get; set; }

    public string Method { get; set; } = PaymentMethods.Wallet;

    public PaymentStatus Status { get; set; } = PaymentStatus.Pending;

    public string? Reference { get; set; }

    public int WalletId { get; set; }
    public Wallet Wallet { get; set; } = null!;

    public int? BookingId { get; set; }
    public Booking? Booking { get; set; }

    public bool IsCredit => IsCreditMethod(Method);

    /// <summary>
    /// True when a payment of this kind adds to the balance. Everything else takes
    /// money out: a booking paid from the wallet, or an owner's earnings transferred
    /// out to their bank.
    /// </summary>
    public static bool IsCreditMethod(string method) => method is PaymentMethods.Card
        or PaymentMethods.Welcome
        or PaymentMethods.Refund
        or PaymentMethods.Commission
        or PaymentMethods.Payout;
}
