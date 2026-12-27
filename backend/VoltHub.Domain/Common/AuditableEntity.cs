namespace VoltHub.Domain.Common;


public abstract class AuditableEntity : BaseEntity
{
    public DateTime CreatedAt { get; set; }
    public bool IsDeleted { get; set; }
    public DateTime? DeletedAt { get; set; }
}
