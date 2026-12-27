namespace VoltHub.Infrastructure.Services;

using VoltHub.Application.Common.Interfaces;

public class DateTimeProvider : IDateTimeProvider
{
    public DateTime UtcNow => DateTime.UtcNow;

    public DateTime LocalNow => DateTime.SpecifyKind(DateTime.Now, DateTimeKind.Unspecified);
}
