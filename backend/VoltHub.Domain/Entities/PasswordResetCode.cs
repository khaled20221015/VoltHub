namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;


public class PasswordResetCode : BaseEntity
{
    public const int LifetimeMinutes = 15;

    public const int MaxAttempts = 5;

    public const int ResendCooldownSeconds = 60;

    public int UserId { get; set; }
    public User User { get; set; } = null!;

    public string CodeHash { get; set; } = string.Empty;

    public DateTime CreatedAt { get; set; }
    public DateTime ExpiresAt { get; set; }

    public int Attempts { get; set; }

    public DateTime? UsedAt { get; set; }

    public bool IsActive(DateTime utcNow) =>
        UsedAt is null && utcNow < ExpiresAt && Attempts < MaxAttempts;
}
