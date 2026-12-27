namespace VoltHub.Domain.Entities;

using VoltHub.Domain.Common;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Enums;
using VoltHub.Domain.Exceptions;


public class Booking : AuditableEntity
{
    public DateTime StartAt { get; set; }
    public DateTime EndAt { get; set; }

    public BookingStatus Status { get; set; } = BookingStatus.Confirmed;

    public int UserId { get; set; }
    public User User { get; set; } = null!;

    public int ChargerId { get; set; }
    public Charger Charger { get; set; } = null!;

    public int ChargingBayId { get; set; }
    public ChargingBay Bay { get; set; } = null!;

    // Power (kW) × number of hours
    public double EstimatedEnergyKWh { get; set; }

    // Energy × price per kWh
    public decimal EstimatedCost { get; set; }

    public decimal BookingFee { get; set; }

    public decimal TotalCharged { get; set; }

    public string? AccessCode { get; set; }

    // ----- Counter: How long electricity actually flowed -----
    // if IsMetered = Ture    => ESP32
    // if IsMetered = False   => NOT ESP32
    public bool IsMetered { get; set; }

    public int ChargedSeconds { get; set; }

    public DateTime? ChargingSince { get; set; }

    public DateTime? DisconnectedAt { get; set; }

    public DateTime? EndedAt { get; set; }

    public DateTime? BatteryFullAt { get; set; }

    public bool IsBatteryFull => BatteryFullAt is not null;

    // Has it been charged before?
    public bool HasEverCharged => ChargedSeconds > 0 || ChargingSince is not null;

    public bool IsCharging => ChargingSince is not null;

    public bool AwaitsDriverDecision => DisconnectedAt is not null && HoldsTheBay;

    public DateTime? CancelledAt { get; set; }

    public int UsedMinutes { get; set; }

    public decimal UsedCost { get; set; }

    public decimal RefundAmount { get; set; }

    // The settlement time is recorded in SettledAt.
    public DateTime? SettledAt { get; set; }

    public decimal OwnerPayout { get; set; }

    public bool IsSettled => SettledAt is not null;

    public ICollection<Payment> Payments { get; set; } = new List<Payment>();

    public ICollection<Rating> Ratings { get; set; } = new List<Rating>();

    // ----- Ratings -----
    // Rating opens only when the session is over (settled) AND power really went into
    // the car (at least one billed minute). A booking cancelled before charging, or one
    // nobody ever plugged into, can never be rated.
    public bool CanBeRated => IsSettled && UsedMinutes > 0;

    public Rating? RatingOf(RatingTarget target) =>
        Ratings.FirstOrDefault(rating => rating.Target == target && !rating.IsDeleted);

    public Rating Rate(RatingTarget target, int authorId, int stars, string? comment)
    {
        if (!IsSettled)
        {
            throw new DomainException("You can rate this once the charging session is over.");
        }

        if (UsedMinutes <= 0)
        {
            throw new DomainException("Nothing was charged on this booking, so there is nothing to rate.");
        }

        if (RatingOf(target) is not null)
        {
            throw new DomainException("This session has already been rated.");
        }

        if (stars < RatingPolicy.MinStars || stars > RatingPolicy.MaxStars)
        {
            throw new DomainException($"Stars go from {RatingPolicy.MinStars} to {RatingPolicy.MaxStars}.");
        }

        var rating = new Rating
        {
            Booking  = this,
            Target   = target,
            AuthorId = authorId,
            Stars    = stars,
            Comment  = string.IsNullOrWhiteSpace(comment) ? null : comment.Trim()
        };

        Ratings.Add(rating);

        return rating;
    }

    public int DurationMinutes => (int)(EndAt - StartAt).TotalMinutes;

    public bool HoldsTheBay => Status is BookingStatus.Confirmed;

    public bool CanCancel(DateTime now) => HoldsTheBay && now < EndAt;

    // This means that a booking code only works if the booking has a code, the booking is active, and the current time falls within the booking period.
    public bool AcceptsCodeAt(DateTime now) =>
        AccessCode is not null && HoldsTheBay && StartAt <= now && now < EndAt;

    public void ChargingStarted(DateTime now)
    {
        DisconnectedAt = null;

        ChargingSince ??= now;
    }
    public void ChargingStopped(DateTime now, bool cablePulled)
    {
        if (ChargingSince is { } since)
        {
            var until   = now < EndAt ? now : EndAt;
            var seconds = (int)(until - since).TotalSeconds;
            if (seconds > 0)
            {
                ChargedSeconds += seconds;
            }
            ChargingSince = null;
        }
        if (cablePulled && DisconnectedAt is null)
        {
            DisconnectedAt = now;
        }
    }

    public int ChargedSecondsAt(DateTime now)
    {
        if (ChargingSince is not { } since)
        {
            return ChargedSeconds;
        }

        var until = now < EndAt ? now : EndAt;
        var live  = (int)(until - since).TotalSeconds;

        return live > 0 ? ChargedSeconds + live : ChargedSeconds;
    }

    public bool BatteryIsFullAt(DateTime now) =>
        IsMetered && ChargedSecondsAt(now) >= ChargingPolicy.BatteryFullSeconds;

    public int BillableMinutesAt(DateTime now)
    {
        var seconds = IsMetered
            ? ChargedSecondsAt(now)
            : (now <= StartAt ? 0 : (int)((now < EndAt ? now : EndAt) - StartAt).TotalSeconds);

        return Math.Min(DurationMinutes, (int)Math.Ceiling(seconds / 60.0));
    }

    public decimal CostForMinutes(int minutes)
    {
        if (minutes <= 0 || DurationMinutes == 0) return 0m;

        return minutes >= DurationMinutes
            ? EstimatedCost
            : Math.Round(EstimatedCost * minutes / DurationMinutes, 2, MidpointRounding.AwayFromZero);
    }

    public decimal RefundIfStoppedAt(DateTime now) =>
        EstimatedCost - CostForMinutes(BillableMinutesAt(now));


    private void Settle(DateTime now, DateTime meterUpTo)
    {
        ChargingStopped(meterUpTo, cablePulled: false);

        var used = BillableMinutesAt(meterUpTo);

        UsedMinutes  = used;
        UsedCost     = CostForMinutes(used);
        RefundAmount = EstimatedCost - UsedCost;

        OwnerPayout = UsedCost;
        SettledAt   = now;

        DisconnectedAt = null;
    }

    public decimal Cancel(DateTime now)
    {
        if (!HoldsTheBay)
        {
            throw new DomainException("This booking is already cancelled or finished.");
        }

        if (now >= EndAt)
        {
            throw new DomainException("This booking has already ended and cannot be cancelled.");
        }

        Status      = BookingStatus.Cancelled;
        CancelledAt = now;

        Settle(now, now);

        return RefundAmount;
    }


    public decimal EndEarly(DateTime now, bool batteryFull = false)
    {
        if (!HoldsTheBay)
        {
            throw new DomainException("This booking is already cancelled or finished.");
        }

        if (now >= EndAt)
        {
            throw new DomainException("This booking has already ended.");
        }

        Status  = BookingStatus.Completed;
        EndedAt = now;

        if (batteryFull)
        {
            BatteryFullAt = now;
        }

        Settle(now, now);

        return RefundAmount;
    }

    
    public decimal Complete(DateTime now)
    {
        if (!HoldsTheBay)
        {
            throw new DomainException("Only a live booking can be completed.");
        }
        if (now < EndAt)
        {
            throw new DomainException("This booking has not ended yet.");
        }
        Status = BookingStatus.Completed;
        Settle(now, EndAt);
        return OwnerPayout;
    }
}
