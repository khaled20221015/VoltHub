namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;

public class RatingConfiguration : IEntityTypeConfiguration<Rating>
{
    public void Configure(EntityTypeBuilder<Rating> builder)
    {
        builder.ToTable("Ratings", table =>
            table.HasCheckConstraint(
                "CK_Ratings_Stars",
                $"[Stars] BETWEEN {RatingPolicy.MinStars} AND {RatingPolicy.MaxStars}"));

        builder.HasKey(rating => rating.Id);

        builder.Property(rating => rating.Target).HasConversion<string>().HasMaxLength(10);
        builder.Property(rating => rating.Comment).HasMaxLength(RatingPolicy.CommentMaxLength);

        builder.HasOne(rating => rating.Booking)
            .WithMany(booking => booking.Ratings)
            .HasForeignKey(rating => rating.BookingId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne(rating => rating.Author)
            .WithMany()
            .HasForeignKey(rating => rating.AuthorId)
            .OnDelete(DeleteBehavior.Restrict);

        // One rating per side per booking: the driver rates the station once,
        // the owner rates the driver once.
        builder.HasIndex(rating => new { rating.BookingId, rating.Target })
            .IsUnique()
            .HasFilter("[IsDeleted] = 0");

        builder.HasIndex(rating => rating.AuthorId);

        builder.HasQueryFilter(rating => !rating.IsDeleted && !rating.Booking.IsDeleted);
    }
}
