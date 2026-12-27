namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Enums;
using VoltHub.Domain.Exceptions;


public class Wallet : AuditableEntity
{
 
    public const decimal WelcomeCredit = 5m;

    public const decimal MaxTopUp   = 1000m;
    public const decimal MaxBalance = 5000m;

    public decimal Balance { get; set; }

    public int UserId { get; set; }
    public User User { get; set; } = null!;

    public ICollection<Payment> Payments { get; set; } = new List<Payment>();

    public static Wallet Open(decimal openingBalance)
    {
        if (openingBalance < 0) throw new ArgumentOutOfRangeException(nameof(openingBalance));

        var wallet = new Wallet { Balance = openingBalance };

        if (openingBalance > 0)
        {
            wallet.Payments.Add(new Payment
            {
                Amount = openingBalance,
                Method = PaymentMethods.Welcome,
                Status = PaymentStatus.Completed
            });
        }

        return wallet;
    }

    public Payment TopUp(decimal amount, string? cardLast4)
    {
        if (amount <= 0)
        {
            throw new DomainException("Enter an amount above zero.");
        }

        if (amount > MaxTopUp)
        {
            throw new DomainException($"The most you can add at once is {MaxTopUp:0} {BookingPolicy.Currency}.");
        }

        if (Balance + amount > MaxBalance)
        {
            throw new DomainException($"A wallet can hold {MaxBalance:0} {BookingPolicy.Currency} at most.");
        }

        Balance += amount;

        var payment = new Payment
        {
            Amount    = amount,
            Method    = PaymentMethods.Card,
            Status    = PaymentStatus.Completed,
            Reference = cardLast4
        };

        Payments.Add(payment);

        return payment;
    }

  
    public Payment Pay(decimal amount, Booking booking)
    {
        if (amount <= 0) throw new ArgumentOutOfRangeException(nameof(amount));

        if (Balance < amount)
        {
            var shortfall = amount - Balance;

            throw new DomainException(
                $"Your balance is {Balance:0.00} {BookingPolicy.Currency} but this booking costs " +
                $"{amount:0.00} {BookingPolicy.Currency}. Top up {shortfall:0.00} {BookingPolicy.Currency} first.");
        }

        Balance -= amount;

        var payment = new Payment
        {
            Amount    = amount,
            Method    = PaymentMethods.Wallet,
            Status    = PaymentStatus.Completed,
            Booking   = booking,
            Reference = "Booking"
        };

        Payments.Add(payment);

        return payment;
    }

    
    public Payment? Refund(decimal amount, Booking booking)
    {
        if (amount < 0) throw new ArgumentOutOfRangeException(nameof(amount));
        if (amount == 0) return null;

        Balance += amount;

        var payment = new Payment
        {
            Amount    = amount,
            Method    = PaymentMethods.Refund,
            Status    = PaymentStatus.Completed,
            Booking   = booking,
            Reference = "Refund"
        };

        Payments.Add(payment);

        return payment;
    }

    /// <summary>
    /// Moves the station owner's earnings out of VoltHub and into their own bank account.
    /// </summary>
    /// <remarks>
    /// Bookings only ever pay money in, so a station owner's wallet would grow without end
    /// and sail past <see cref="MaxBalance"/>. The platform settles owners once a week
    /// instead - see <see cref="PayoutPolicy"/> - which is why Earnings shows what came in
    /// since the last transfer rather than every booking the station ever had.
    /// </remarks>
    public Payment Withdraw(decimal amount, string reference)
    {
        if (amount <= 0) throw new ArgumentOutOfRangeException(nameof(amount));

        if (Balance < amount)
        {
            throw new DomainException(
                $"The wallet holds {Balance:0.00} {BookingPolicy.Currency}, so " +
                $"{amount:0.00} {BookingPolicy.Currency} cannot be transferred out.");
        }

        Balance -= amount;

        var payment = new Payment
        {
            Amount    = amount,
            Method    = PaymentMethods.Withdrawal,
            Status    = PaymentStatus.Completed,
            Reference = reference
        };

        Payments.Add(payment);

        return payment;
    }

  
    public Payment? Receive(decimal amount, Booking booking, string method)
    {
        if (amount < 0) throw new ArgumentOutOfRangeException(nameof(amount));
        if (amount == 0) return null;

        Balance += amount;

        var payment = new Payment
        {
            Amount    = amount,
            Method    = method,
            Status    = PaymentStatus.Completed,
            Booking   = booking,
            Reference = method
        };

        Payments.Add(payment);

        return payment;
    }
}
