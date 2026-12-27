namespace VoltHub.Infrastructure.Persistence.Configurations;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using VoltHub.Domain.Entities;

public class WalletConfiguration : IEntityTypeConfiguration<Wallet>
{
    public void Configure(EntityTypeBuilder<Wallet> builder)
    {
        builder.ToTable("Wallets");

        builder.HasKey(wallet => wallet.Id);

        builder.Property(wallet => wallet.Balance).HasPrecision(12, 2);

        builder.HasOne(wallet => wallet.User)
            .WithOne(user => user.Wallet)
            .HasForeignKey<Wallet>(wallet => wallet.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasIndex(wallet => wallet.UserId).IsUnique();

        builder.HasQueryFilter(wallet => !wallet.IsDeleted);
    }
}
