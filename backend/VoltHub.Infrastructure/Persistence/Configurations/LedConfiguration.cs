namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class LedConfiguration : IEntityTypeConfiguration<Led>
{
    public void Configure(EntityTypeBuilder<Led> builder)
    {
        builder.ToTable("Leds");

        builder.HasKey(led => led.Id);

        builder.Property(led => led.Name).IsRequired().HasMaxLength(20);
        builder.HasIndex(led => led.Name).IsUnique();

        builder.HasOne(led => led.Bay)
            .WithOne(bay => bay.Led)
            .HasForeignKey<Led>(led => led.ChargingBayId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasQueryFilter(led => !led.Bay.IsDeleted);
    }
}
