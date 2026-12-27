namespace VoltHub.Application.Common.Interfaces.Persistence;

using VoltHub.Domain.Entities;

public interface IBookingRepository
{
 
    Task<IReadOnlyList<Booking>> GetHoldingForChargerAsync(
        int chargerId, DateTime from, DateTime to, CancellationToken cancellationToken = default);

    Task<bool> HasOverlapAsync(int bayId, DateTime start, DateTime end, CancellationToken cancellationToken = default);

    
    Task<IReadOnlyList<Booking>> GetDueForSettlementAsync(DateTime now, CancellationToken cancellationToken = default);

    Task<Booking?> GetByIdAsync(int id, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Booking>> GetForOwnerAsync(int ownerId, DateTime from, DateTime to, CancellationToken cancellationToken = default);

   
    Task<IReadOnlyList<Booking>> GetSettledForOwnerAsync(int ownerId, DateTime from, DateTime to, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Booking>> GetByUserAsync(int userId, CancellationToken cancellationToken = default);

    // Sessions at the owner's places that are over and really charged, newest first:
    // the ones the owner can rate the driver for.
    Task<IReadOnlyList<Booking>> GetFinishedForOwnerAsync(int ownerId, int take, CancellationToken cancellationToken = default);

 
    Task<IReadOnlyList<Booking>> GetByUserBetweenAsync(
        int userId, DateTime from, DateTime to, CancellationToken cancellationToken = default);

   
    Task<IReadOnlyList<string>> GetLiveAccessCodesAsync(int chargerId, DateTime now, CancellationToken cancellationToken = default);


    Task<IReadOnlyList<Booking>> GetRunningForBaysAsync(
        IReadOnlyCollection<int> bayIds, DateTime now, CancellationToken cancellationToken = default);

    Task AddAsync(Booking booking, CancellationToken cancellationToken = default);
}
