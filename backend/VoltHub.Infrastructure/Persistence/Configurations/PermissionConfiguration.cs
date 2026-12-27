namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class PermissionConfiguration : IEntityTypeConfiguration<Permission>
{
    public void Configure(EntityTypeBuilder<Permission> builder)
    {
        builder.ToTable("Permissions");

        builder.HasKey(permission => permission.Id);

        builder.Property(permission => permission.Name).IsRequired().HasMaxLength(100);
        builder.Property(permission => permission.Group).IsRequired().HasMaxLength(50);
        builder.Property(permission => permission.Description).HasMaxLength(250);

        builder.HasIndex(permission => permission.Name)
            .IsUnique()
            .HasDatabaseName("IX_Permissions_Name");
    }
}
