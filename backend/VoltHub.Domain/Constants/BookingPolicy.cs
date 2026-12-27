namespace VoltHub.Domain.Constants;

public static class BookingPolicy
{
    public const string Currency = "JOD";
    public const decimal Fee = 0.50m;
    public const int SlotMinutes = 15; // divided into 15-minute
    public const int MinMinutes = 15;  
    public const int MaxMinutes = 240; // Max Booking 4 hours
    public const int MaxDaysAhead = 7;
}
