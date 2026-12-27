namespace VoltHub.Domain.Enums;

// Who or what a rating is about.
//   Station: the EV Driver rated the station they charged at.
//   Driver:  the Station Owner rated the driver who charged at their station.
public enum RatingTarget
{
    Station = 1,
    Driver  = 2
}
