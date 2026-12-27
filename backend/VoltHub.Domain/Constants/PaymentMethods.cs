namespace VoltHub.Domain.Constants;


public static class PaymentMethods
{
    public const string Wallet = "Wallet"; // Payment for booking
    public const string Card = "Card";
    public const string Welcome = "Welcome";
    public const string Refund = "Refund";
    public const string Commission = "Commission"; // Admin fees
    public const string Payout = "Payout"; // Owner's profits
    public const string Withdrawal = "Withdrawal"; // Money leaving for the owner's bank
}
