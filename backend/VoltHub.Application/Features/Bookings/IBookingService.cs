namespace VoltHub.Application.Features.Bookings;

using VoltHub.Application.Features.Bookings.Dtos;

public interface IBookingService
{
    Task<AvailabilityDto> GetAvailabilityAsync(int chargerId, DateOnly? date, CancellationToken cancellationToken = default);

    Task<BookingDto> CreateAsync(CreateBookingRequest request, CancellationToken cancellationToken = default);

    Task<BookingDto> CancelAsync(int id, CancellationToken cancellationToken = default);

    Task<int> SettleFinishedAsync(CancellationToken cancellationToken = default);

    Task<IReadOnlyList<BookingDto>> GetMineAsync(CancellationToken cancellationToken = default);
}
