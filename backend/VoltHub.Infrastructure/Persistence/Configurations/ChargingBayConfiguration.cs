namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class ChargingBayConfiguration : IEntityTypeConfiguration<ChargingBay>
{
    public void Configure(EntityTypeBuilder<ChargingBay> builder)
    {
        builder.ToTable("ChargingBays");

        builder.HasKey(bay => bay.Id);

        builder.Property(bay => bay.Label).IsRequired().HasMaxLength(40);

        builder.Property(bay => bay.Speed).HasConversion<string>().HasMaxLength(10);
        builder.Property(bay => bay.Status).HasConversion<string>().HasMaxLength(20);

        builder.Property(bay => bay.PricePerKWh).HasPrecision(10, 3);

        builder.HasOne(bay => bay.Charger)
            .WithMany(charger => charger.Bays)
            .HasForeignKey(bay => bay.ChargerId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasIndex(bay => bay.ChargerId);

        builder.HasQueryFilter(bay => !bay.IsDeleted);
    }
}
