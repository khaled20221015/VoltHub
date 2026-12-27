namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class RoleConfiguration : IEntityTypeConfiguration<Role>
{
    public void Configure(EntityTypeBuilder<Role> builder)
    {
        builder.ToTable("Roles");

        builder.HasKey(role => role.Id);

        builder.Property(role => role.Name).IsRequired().HasMaxLength(50);
        builder.Property(role => role.NormalizedName).IsRequired().HasMaxLength(50);
        builder.Property(role => role.Description).HasMaxLength(250);

        builder.HasIndex(role => role.NormalizedName)
            .IsUnique()
            .HasFilter("[IsDeleted] = 0")
            .HasDatabaseName("IX_Roles_NormalizedName");

        builder.HasQueryFilter(role => !role.IsDeleted);
    }
}
