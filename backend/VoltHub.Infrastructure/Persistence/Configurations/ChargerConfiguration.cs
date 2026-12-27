namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class ChargerConfiguration : IEntityTypeConfiguration<Charger>
{
    public void Configure(EntityTypeBuilder<Charger> builder)
    {
        builder.ToTable("Chargers");

        builder.HasKey(charger => charger.Id);

        builder.HasDiscriminator(charger => charger.Type)
            .HasValue<ChargingStation>(ChargerType.Station)
            .HasValue<HomeCharger>(ChargerType.Home);

        builder.Property(charger => charger.Name).IsRequired().HasMaxLength(120);
        builder.Property(charger => charger.Address).HasMaxLength(250);

        builder.Property(charger => charger.Status).HasConversion<string>().HasMaxLength(20);
        builder.Property(charger => charger.Approval).HasConversion<string>().HasMaxLength(20);
        builder.Property(charger => charger.Type).HasConversion<string>().HasMaxLength(20);

        builder.Property(charger => charger.OpensAtMinutes).HasDefaultValue(0);
        builder.Property(charger => charger.ClosesAtMinutes).HasDefaultValue(Charger.MinutesPerDay);

        builder.HasOne(charger => charger.Owner)
            .WithMany(user => user.Chargers)
            .HasForeignKey(charger => charger.OwnerId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne(charger => charger.ReviewedBy)
            .WithMany()
            .HasForeignKey(charger => charger.ReviewedById)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasIndex(charger => new { charger.Latitude, charger.Longitude });
        builder.HasIndex(charger => charger.Type);

        builder.HasIndex(charger => charger.Approval);

        builder.HasQueryFilter(charger => !charger.IsDeleted);
    }
}
