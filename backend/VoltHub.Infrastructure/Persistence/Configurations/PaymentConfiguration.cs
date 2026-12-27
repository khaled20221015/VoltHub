namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class PaymentConfiguration : IEntityTypeConfiguration<Payment>
{
    public void Configure(EntityTypeBuilder<Payment> builder)
    {
        builder.ToTable("Payments");

        builder.HasKey(payment => payment.Id);

        builder.Property(payment => payment.Amount).HasPrecision(12, 2);
        builder.Property(payment => payment.Method).IsRequired().HasMaxLength(30);
        builder.Property(payment => payment.Status).HasConversion<string>().HasMaxLength(20);
        builder.Property(payment => payment.Reference).HasMaxLength(50);

        builder.HasOne(payment => payment.Wallet)
            .WithMany(wallet => wallet.Payments)
            .HasForeignKey(payment => payment.WalletId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(payment => payment.Booking)
            .WithMany(booking => booking.Payments)
            .HasForeignKey(payment => payment.BookingId)
            .OnDelete(DeleteBehavior.SetNull);
    }
}
