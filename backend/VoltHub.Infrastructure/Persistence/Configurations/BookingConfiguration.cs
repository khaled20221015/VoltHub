namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class BookingConfiguration : IEntityTypeConfiguration<Booking>
{
    public void Configure(EntityTypeBuilder<Booking> builder)
    {
        builder.ToTable("Bookings");

        builder.HasKey(booking => booking.Id);

        builder.Property(booking => booking.Status).HasConversion<string>().HasMaxLength(20);

        builder.Property(booking => booking.EstimatedCost).HasPrecision(12, 2);
        builder.Property(booking => booking.BookingFee).HasPrecision(12, 2);
        builder.Property(booking => booking.TotalCharged).HasPrecision(12, 2);
        builder.Property(booking => booking.UsedCost).HasPrecision(12, 2);
        builder.Property(booking => booking.RefundAmount).HasPrecision(12, 2);
        builder.Property(booking => booking.OwnerPayout).HasPrecision(12, 2);

        builder.Property(booking => booking.AccessCode).HasMaxLength(6);

        builder.HasOne(booking => booking.User)
            .WithMany(user => user.Bookings)
            .HasForeignKey(booking => booking.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne(booking => booking.Charger)
            .WithMany(charger => charger.Bookings)
            .HasForeignKey(booking => booking.ChargerId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne(booking => booking.Bay)
            .WithMany(bay => bay.Bookings)
            .HasForeignKey(booking => booking.ChargingBayId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasIndex(booking => new { booking.ChargingBayId, booking.StartAt });
        builder.HasIndex(booking => new { booking.ChargerId, booking.StartAt });

        builder.HasQueryFilter(booking => !booking.IsDeleted);
    }
}
