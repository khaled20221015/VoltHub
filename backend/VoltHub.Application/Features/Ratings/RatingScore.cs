namespace VoltHub.Application.Features.Ratings;

// The average stars of a station or a driver, and how many ratings it is made of.
public record RatingScore(double Average, int Count);
