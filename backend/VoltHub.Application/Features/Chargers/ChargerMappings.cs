namespace VoltHub.Application.Features.Chargers;

using VoltHub.Application.Features.Chargers.Dtos;
using VoltHub.Domain.Entities;

public static class ChargerMappings
{
    public static ChargerDto ToDto(this Charger charger, double? distanceKm = null) => new()
    {
        Id         = charger.Id,
        Name       = charger.Name,
        Address    = charger.Address,
        Latitude   = charger.Latitude,
        Longitude  = charger.Longitude,
        Type       = charger.Type,
        Status     = charger.Status,
        OwnerName  = charger.Owner?.FullName ?? string.Empty,

        OpensAt      = Bookings.BookingMappings.ToClock(charger.OpensAtMinutes),
        ClosesAt     = Bookings.BookingMappings.ToClock(charger.ClosesAtMinutes),
        IsOpenAllDay = charger.IsOpenAllDay,
        DistanceKm = distanceKm,

        Approval    = charger.Approval,
        SubmittedAt = charger.CreatedAt,

        Bays = charger.Bays
            .OrderBy(bay => bay.Speed)
            .ThenBy(bay => bay.PricePerKWh)
            .Select(bay => bay.ToDto())
            .ToList()
    };

    public static ChargerBayDto ToDto(this ChargingBay bay) => new()
    {
        Id          = bay.Id,
        Label       = bay.Label,
        Speed       = bay.Speed,
        PricePerKWh = bay.PricePerKWh,
        PowerKw     = bay.PowerKw,
        Status      = bay.Status
    };
}
