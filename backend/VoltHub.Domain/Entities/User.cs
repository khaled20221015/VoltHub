namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;

public class User : AuditableEntity
{
    public string UserName { get; set; } = string.Empty;

    public string NormalizedUserName { get; set; } = string.Empty;

    public string Email { get; set; } = string.Empty;

    public string NormalizedEmail { get; set; } = string.Empty;

    public string FullName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }

    public string PasswordHash { get; set; } = string.Empty;

    public ICollection<UserRole> UserRoles { get; set; } = new List<UserRole>();
    public ICollection<RefreshToken> RefreshTokens { get; set; } = new List<RefreshToken>();
    public ICollection<PasswordResetCode> PasswordResetCodes { get; set; } = new List<PasswordResetCode>();

    public ICollection<Charger> Chargers { get; set; } = new List<Charger>();

    public ICollection<Booking> Bookings { get; set; } = new List<Booking>();

    public Wallet? Wallet { get; set; }
}
