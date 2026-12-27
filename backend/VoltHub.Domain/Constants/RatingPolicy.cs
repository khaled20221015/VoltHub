namespace VoltHub.Domain.Constants;

public static class RatingPolicy
{
    public const int MinStars = 1;
    public const int MaxStars = 5;

    public const int CommentMaxLength = 500;

    // How many written ratings a list sends at most (station page, driver profile).
    public const int LatestShown = 20;

    // How many finished sessions the owner's "Rate drivers" page lists.
    public const int OwnerSessionsShown = 50;
}
