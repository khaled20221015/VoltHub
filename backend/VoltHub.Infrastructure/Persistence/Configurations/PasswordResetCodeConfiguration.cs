namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class PasswordResetCodeConfiguration : IEntityTypeConfiguration<PasswordResetCode>
{
    public void Configure(EntityTypeBuilder<PasswordResetCode> builder)
    {
        builder.ToTable("PasswordResetCodes");

        builder.HasKey(code => code.Id);

        builder.Property(code => code.CodeHash).IsRequired().HasMaxLength(200);

        builder.HasIndex(code => new { code.UserId, code.CreatedAt })
            .HasDatabaseName("IX_PasswordResetCodes_UserId_CreatedAt");

        builder.HasOne(code => code.User)
            .WithMany(user => user.PasswordResetCodes)
            .HasForeignKey(code => code.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasQueryFilter(code => !code.User.IsDeleted);
    }
}
