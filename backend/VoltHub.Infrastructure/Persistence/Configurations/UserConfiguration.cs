namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class UserConfiguration : IEntityTypeConfiguration<User>
{
    public void Configure(EntityTypeBuilder<User> builder)
    {
        builder.ToTable("Users");

        builder.HasKey(user => user.Id);

        builder.Property(user => user.UserName).IsRequired().HasMaxLength(50);
        builder.Property(user => user.NormalizedUserName).IsRequired().HasMaxLength(50);
        builder.Property(user => user.Email).IsRequired().HasMaxLength(150);
        builder.Property(user => user.NormalizedEmail).IsRequired().HasMaxLength(150);
        builder.Property(user => user.FullName).IsRequired().HasMaxLength(150);
        builder.Property(user => user.PhoneNumber).HasMaxLength(30);
        builder.Property(user => user.PasswordHash).IsRequired().HasMaxLength(200);

        builder.HasIndex(user => user.NormalizedUserName)
            .IsUnique()
            .HasFilter("[IsDeleted] = 0")
            .HasDatabaseName("IX_Users_NormalizedUserName");

        builder.HasIndex(user => user.NormalizedEmail)
            .IsUnique()
            .HasFilter("[IsDeleted] = 0")
            .HasDatabaseName("IX_Users_NormalizedEmail");

        builder.HasQueryFilter(user => !user.IsDeleted);
    }
}
