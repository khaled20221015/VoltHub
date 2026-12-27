namespace VoltHub.Infrastructure.Persistence.Seed;

using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using VoltHub.Application.Common.Interfaces;
using VoltHub.Domain.Constants;
using VoltHub.Domain.Entities;
using VoltHub.Domain.Enums;

public class DemoDataSeeder
{
    private static readonly (string UserName, string FullName)[] Drivers =
    {
        ("demo.omar",   "Omar Haddad"),
        ("demo.lina",   "Lina Saleh"),
        ("demo.yousef", "Yousef Nasser"),
        ("demo.rania",  "Rania Khoury"),
        ("demo.faisal", "Faisal Qasem")
    };

    private static readonly int[] FastLengths = { 30, 45, 60 };
    private static readonly int[] SlowLengths = { 60, 90, 120, 180 };

    // What a person actually puts on a charging wallet at one go.
    private static readonly decimal[] TopUpSizes = { 10m, 20m, 25m, 50m, 100m };

    private const string DemoCardLast4 = "4242";

    // What a demo driver writes about a station, by how many stars they gave.
    private static readonly string[] StationGood =
    {
        "Fast charging and easy to find.",
        "Clean spot, the charger worked first time.",
        "The bay was free right on time.",
        "Smooth session, will come back.",
        "Good price for the speed.",
        "Easy parking and a clear sign for the bay."
    };

    private static readonly string[] StationOkay =
    {
        "Worked fine but the bay was hard to find.",
        "OK, though the cable is a bit short.",
        "Charging was slower than I expected."
    };

    private static readonly string[] StationBad =
    {
        "The cable looked damaged, had to be careful.",
        "A petrol car was blocking the bay when I arrived.",
        "Very slow for a fast bay."
    };

    // What a station owner writes about a demo driver.
    private static readonly string[] DriverGood =
    {
        "Arrived on time and left the bay clean.",
        "Hung the cable back properly. Thank you!",
        "Left right when the slot ended.",
        "Perfect, welcome back any time."
    };

    private static readonly string[] DriverOkay =
    {
        "Stayed a few minutes past the slot.",
        "Fine, but parked across two bays."
    };

    private static readonly string[] DriverBad =
    {
        "Left the charging cable on the floor again.",
        "Threw the cable down instead of hanging it up.",
        "Overstayed the booking and blocked the next driver."
    };

    private readonly VoltHubDbContext _context;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IDateTimeProvider _clock;
    private readonly SeedSettings _settings;
    private readonly ILogger<DemoDataSeeder> _logger;

    private readonly Dictionary<int, Wallet> _wallets = new();

    public DemoDataSeeder(
        VoltHubDbContext context,
        IPasswordHasher passwordHasher,
        IDateTimeProvider clock,
        IOptions<SeedSettings> settings,
        ILogger<DemoDataSeeder> logger)
    {
        _context        = context;
        _passwordHasher = passwordHasher;
        _clock          = clock;
        _settings       = settings.Value;
        _logger         = logger;
    }

    public async Task RunAsync(CancellationToken cancellationToken = default)
    {
        if (!_settings.DemoData)
        {
            return;
        }

        var adminId = await _context.UserRoles
            .Where(userRole => userRole.Role.NormalizedName == RoleNames.Admin.ToUpperInvariant())
            .OrderBy(userRole => userRole.UserId)
            .Select(userRole => (int?)userRole.UserId)
            .FirstOrDefaultAsync(cancellationToken);

        if (adminId is null)
        {
            _logger.LogWarning("Demo data skipped: there is no administrator to receive the booking fees yet.");
            return;
        }

        // A bay with a lamp is wired to the real ESP32 board. Its history is whatever was
        // booked through the app against the hardware, and made-up bookings would bury those
        // few real tests and put revenue on a station nobody charged at - so the demo data
        // stays away from it entirely.
        var bays = await _context.ChargingBays
            .Include(bay => bay.Charger)
            .Include(bay => bay.Led)
            .Where(bay => bay.Charger.Approval == ApprovalStatus.Approved)
            .Where(bay => bay.Status != ChargerStatus.Offline && bay.Charger.Status != ChargerStatus.Offline)
            .Where(bay => bay.Led == null)
            .OrderBy(bay => bay.Id)
            .ToListAsync(cancellationToken);

        if (bays.Count == 0)
        {
            _logger.LogInformation(
                "Demo data skipped: no approved station or home to book yet (bays wired to the board do not count).");
            return;
        }

        var drivers = await EnsureDriversAsync(cancellationToken);

        if (drivers.Count == 0)
        {
            return;
        }

        var now        = _clock.LocalNow;
        var monthStart = new DateTime(now.Year, now.Month, 1);

        // The window always covers this month; DemoDaysBack can push it further back so a
        // driver's spending chart has more than a few days of history to draw.
        var windowStart = _settings.DemoDaysBack > 0
            ? monthStart < now.Date.AddDays(-_settings.DemoDaysBack)
                ? monthStart
                : now.Date.AddDays(-_settings.DemoDaysBack)
            : monthStart;

        var days = Enumerable.Range(0, (now.Date - windowStart).Days + 1)
            .Select(offset => windowStart.AddDays(offset))
            .ToList();

        var bayIds = bays.Select(bay => bay.Id).ToList();
        var taken  = bays.ToDictionary(bay => bay.Id, _ => new List<(DateTime Start, DateTime End)>());

        var held = await _context.Bookings
            .Where(booking => bayIds.Contains(booking.ChargingBayId))
            .Where(booking => booking.Status != BookingStatus.Cancelled && booking.EndAt > windowStart)
            .Select(booking => new { booking.ChargingBayId, booking.StartAt, booking.EndAt })
            .ToListAsync(cancellationToken);

        foreach (var booking in held)
        {
            taken[booking.ChargingBayId].Add((booking.StartAt, booking.EndAt));
        }

        // Re-running must not double-fill, so a bay that already has a booking on a day is
        // left alone for that day. Asking per bay rather than per day means a brand new bay
        // still gets filled on days where some other bay was already busy.
        var alreadyFilled = held
            .Select(booking => (booking.ChargingBayId, booking.StartAt.Date))
            .ToHashSet();

        if (days.Count == 0)
        {
            _logger.LogInformation("Demo data: nothing to fill.");
            return;
        }

        var added = new List<Booking>();

        foreach (var day in days)
        {
            var random = new Random(day.Year * 10_000 + day.Month * 100 + day.Day);

            foreach (var bay in bays)
            {
                if (alreadyFilled.Contains((bay.Id, day)))
                {
                    continue;
                }

                var wantedMinutes = HoursPerDay(bay) * Popularity(bay.Charger) * (0.5 + random.NextDouble()) * 60;
                var bookedMinutes = 0;

                for (var attempt = 0; attempt < 16 && bookedMinutes < wantedMinutes; attempt++)
                {
                    var lengths = bay.Speed == ChargingSpeed.Fast ? FastLengths : SlowLengths;
                    var minutes = lengths[random.Next(lengths.Length)];

                    var start = day.AddMinutes(BookingPolicy.SlotMinutes * random.Next(7 * 4, 21 * 4 + 1));
                    var end   = start.AddMinutes(minutes);

                    if (!Fits(bay, start, end, taken[bay.Id]))
                    {
                        continue;
                    }

                    var driver  = drivers[random.Next(drivers.Count)];
                    var booking = await BookAsync(
                        bay, driver, adminId.Value, start, end, now, random, cancellationToken);

                    if (booking is null)
                    {
                        continue;   // that driver could not pay; the slot stays free
                    }

                    taken[bay.Id].Add((start, end));
                    bookedMinutes += minutes;

                    added.Add(booking);
                }
            }
        }

        await _context.SaveChangesAsync(cancellationToken);

        await SettleOwnersAsync(now, cancellationToken);

        await RateHistoryAsync(now, cancellationToken);

        var settled = added.Where(booking => booking.IsSettled).ToList();

        _logger.LogInformation(
            "Demo data: added {Count} booking(s) over {Days} day(s); {Settled} already over paid owners {Payout} {Currency}, and {Fees} {Currency} in fees went to the administrator.",
            added.Count, days.Count, settled.Count, settled.Sum(booking => booking.OwnerPayout),
            BookingPolicy.Currency, added.Sum(booking => booking.BookingFee), BookingPolicy.Currency);
    }

    /// <summary>
    /// Sweeps every station owner's earnings out to their bank account, one transfer a week.
    /// </summary>
    /// <remarks>
    /// Bookings only ever pay an owner in, so without this a demo owner would be sitting on
    /// every dinar their stations ever took - thousands of them, well past
    /// <see cref="Wallet.MaxBalance"/> - and Earnings would read like a lifetime total
    /// instead of a balance. One transfer a week, on <see cref="PayoutPolicy.Day"/>, leaves
    /// the wallet holding what has come in since the last one.
    /// <br/>
    /// Running again is safe: a week that was already transferred is skipped, so the first
    /// run settles the weeks that have gone by and later runs only settle a new week once it
    /// has come round.
    /// </remarks>
    private async Task SettleOwnersAsync(DateTime now, CancellationToken cancellationToken)
    {
        var ownerIds = await _context.Users
            .Where(user => user.UserRoles.Any(
                userRole => userRole.Role.NormalizedName == RoleNames.StationOwner.ToUpperInvariant()))
            .Select(user => user.Id)
            .ToListAsync(cancellationToken);

        var transferred = 0;
        var movedOut    = 0m;

        foreach (var ownerId in ownerIds)
        {
            var wallet = _wallets.TryGetValue(ownerId, out var cached)
                ? cached
                : await _context.Wallets.FirstOrDefaultAsync(
                    candidate => candidate.UserId == ownerId, cancellationToken);

            if (wallet is null)
            {
                continue;   // nothing has ever been earned here
            }

            // The running history as (when, how much it moved the balance), so the balance
            // standing at any past moment can be worked out.
            var history = await _context.Payments
                .Where(payment => payment.WalletId == wallet.Id)
                .Select(payment => new { payment.CreatedAt, payment.Amount, payment.Method })
                .ToListAsync(cancellationToken);

            if (history.Count == 0)
            {
                continue;
            }

            var ledger = history
                .Select(row => (
                    At: FromUtc(row.CreatedAt),
                    Moves: Payment.IsCreditMethod(row.Method) ? row.Amount : -row.Amount))
                .ToList();

            var done = history
                .Where(row => row.Method == PaymentMethods.Withdrawal)
                .Select(row => FromUtc(row.CreatedAt))
                .ToHashSet();

            foreach (var transfer in PayoutPolicy.TransfersBetween(ledger.Min(row => row.At), now))
            {
                if (done.Contains(transfer))
                {
                    continue;
                }

                var standing = ledger.Where(row => row.At < transfer).Sum(row => row.Moves);

                if (standing <= 0)
                {
                    continue;   // a quiet week: nothing to send
                }

                Stamp(wallet.Withdraw(standing, "Weekly payout"), transfer);

                ledger.Add((transfer, -standing));

                transferred++;
                movedOut += standing;
            }
        }

        if (transferred == 0)
        {
            return;
        }

        await _context.SaveChangesAsync(cancellationToken);

        _logger.LogInformation(
            "Demo data: {Count} weekly transfer(s) moved {Amount} {Currency} of earnings out to the owners' banks.",
            transferred, movedOut, BookingPolicy.Currency);
    }

    /// <summary>
    /// Gives the demo history some ratings, so station pages and the owner's "Rate drivers"
    /// list are not empty in a demo.
    /// </summary>
    /// <remarks>
    /// Only sessions that ended before today, that really charged, at a bay with no lamp
    /// (never the board-wired station), and that nobody has rated yet. About two thirds get
    /// a driver's rating and about half an owner's; the rest are left for a person to rate
    /// live. The dice are seeded by the booking id, so running again never adds a second
    /// rating or changes what a booking already got.
    /// </remarks>
    private async Task RateHistoryAsync(DateTime now, CancellationToken cancellationToken)
    {
        var bookings = await _context.Bookings
            .Include(booking => booking.Charger)
            .Include(booking => booking.Ratings)
            .Where(booking => booking.SettledAt != null && booking.UsedMinutes > 0)
            .Where(booking => booking.EndAt < now.Date)
            .Where(booking => booking.Bay.Led == null)
            .Where(booking => !booking.Ratings.Any())
            .ToListAsync(cancellationToken);

        var added = 0;

        foreach (var booking in bookings)
        {
            var random = new Random(booking.Id * 7919);

            var rateStation = random.NextDouble() < 0.65;
            var rateDriver  = random.NextDouble() < 0.55;

            if (rateStation)
            {
                // Every fifth place is a weaker one, so the averages are not all alike.
                var stars = DemoStars(random, booking.ChargerId % 5 == 0 ? -1 : 0);

                var rating = booking.Rate(
                    RatingTarget.Station, booking.UserId, stars, DemoComment(random, stars, StationGood, StationOkay, StationBad));

                rating.CreatedAt = ToUtc(RatedAt(booking, random, now));
                added++;
            }

            if (rateDriver)
            {
                // And every fourth driver is the one who leaves the cable on the floor.
                var stars = DemoStars(random, booking.UserId % 4 == 0 ? -1 : 0);

                var rating = booking.Rate(
                    RatingTarget.Driver, booking.Charger.OwnerId, stars, DemoComment(random, stars, DriverGood, DriverOkay, DriverBad));

                rating.CreatedAt = ToUtc(RatedAt(booking, random, now));
                added++;
            }
        }

        if (added == 0)
        {
            return;
        }

        await _context.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("Demo data: added {Count} rating(s) to finished sessions.", added);
    }

    private static int DemoStars(Random random, int shift)
    {
        var roll = random.NextDouble();

        var stars = roll < 0.45 ? 5
                  : roll < 0.75 ? 4
                  : roll < 0.88 ? 3
                  : roll < 0.96 ? 2
                  : 1;

        return Math.Clamp(stars + shift, RatingPolicy.MinStars, RatingPolicy.MaxStars);
    }

    private static string? DemoComment(Random random, int stars, string[] good, string[] okay, string[] bad)
    {
        if (random.NextDouble() < 0.4)
        {
            return null;   // plenty of people just tap the stars
        }

        var pool = stars >= 4 ? good : stars == 3 ? okay : bad;

        return pool[random.Next(pool.Length)];
    }

    private static DateTime RatedAt(Booking booking, Random random, DateTime now)
    {
        var at = booking.EndAt.AddMinutes(5 + random.Next(12 * 60));

        return at < now ? at : now;
    }

    /// <summary>
    /// The smallest amount a person would plausibly put on their wallet to cover a shortfall.
    /// </summary>
    private static decimal TopUpFor(decimal shortfall, Random random)
    {
        var enough = TopUpSizes.Where(size => size >= shortfall).ToArray();

        return enough.Length > 0
            ? enough[random.Next(enough.Length)]
            : Math.Ceiling(shortfall / 10m) * 10m;
    }

    private async Task<Booking?> BookAsync(
        ChargingBay bay, User driver, int adminId, DateTime start, DateTime end, DateTime now, Random random,
        CancellationToken cancellationToken)
    {
        var quote = bay.Quote((int)(end - start).TotalMinutes);

        var bookedAt = start.AddHours(-(1 + random.Next(30)));
        if (bookedAt > now) bookedAt = now.AddMinutes(-1);

        var booking = new Booking
        {
            UserId             = driver.Id,
            ChargerId          = bay.ChargerId,
            ChargingBayId      = bay.Id,
            StartAt            = start,
            EndAt              = end,
            Status             = BookingStatus.Confirmed,
            EstimatedEnergyKWh = quote.EnergyKWh,
            EstimatedCost      = quote.EstimatedCost,
            BookingFee         = quote.BookingFee,
            TotalCharged       = quote.Total,
            IsMetered          = bay.Led is not null,
            CreatedAt          = ToUtc(bookedAt)
        };

        var driverWallet = await WalletAsync(driver.Id, Wallet.WelcomeCredit, driver.CreatedAt, cancellationToken);
        var adminWallet  = await WalletAsync(adminId, 0m, ToUtc(bookedAt), cancellationToken);
        var ownerWallet  = await WalletAsync(bay.Charger.OwnerId, 0m, ToUtc(bookedAt), cancellationToken);

        if (driverWallet.Balance < quote.Total)
        {
            var topUp = TopUpFor(quote.Total - driverWallet.Balance, random);

            if (driverWallet.Balance + topUp > Wallet.MaxBalance)
            {
                return null;   // too rich to top up and too poor to pay: leave the slot free
            }

            Stamp(driverWallet.TopUp(topUp, DemoCardLast4), bookedAt.AddMinutes(-3));
        }

        Stamp(driverWallet.Pay(quote.Total, booking), bookedAt);
        Stamp(adminWallet.Receive(quote.BookingFee, booking, PaymentMethods.Commission), bookedAt);

        if (end <= now)
        {
            booking.ChargedSeconds = (int)(end - start).TotalSeconds;

            var payout = booking.Complete(end);
            Stamp(ownerWallet.Receive(payout, booking, PaymentMethods.Payout), end);
        }

        _context.Bookings.Add(booking);

        return booking;
    }

    private async Task<List<User>> EnsureDriversAsync(CancellationToken cancellationToken)
    {
        var wanted = Drivers.Select(driver => driver.UserName.ToUpperInvariant()).ToList();

        var existing = await _context.Users
            .IgnoreQueryFilters()
            .Where(user => wanted.Contains(user.NormalizedUserName))
            .ToListAsync(cancellationToken);

        var missing = Drivers
            .Where(driver => existing.All(user => user.NormalizedUserName != driver.UserName.ToUpperInvariant()))
            .ToList();

        if (missing.Count > 0)
        {
            var driverRole = await _context.Roles
                .FirstOrDefaultAsync(role => role.NormalizedName == RoleNames.EvDriver.ToUpperInvariant(), cancellationToken);

            var password = string.IsNullOrWhiteSpace(_settings.DemoDriverPassword)
                ? Guid.NewGuid().ToString("N")
                : _settings.DemoDriverPassword;

            // They have to have joined before the oldest booking we are about to write.
            var now      = _clock.LocalNow;
            var earliest = new DateTime(now.Year, now.Month, 1).AddMonths(-1);
            var joined   = ToUtc(_settings.DemoDaysBack > 0 && now.Date.AddDays(-_settings.DemoDaysBack - 1) < earliest
                ? now.Date.AddDays(-_settings.DemoDaysBack - 1)
                : earliest);

            foreach (var (userName, fullName) in missing)
            {
                var user = new User
                {
                    UserName           = userName,
                    NormalizedUserName = userName.ToUpperInvariant(),
                    Email              = $"{userName}@volthub.local",
                    NormalizedEmail    = $"{userName}@volthub.local".ToUpperInvariant(),
                    FullName           = fullName,
                    PasswordHash       = _passwordHasher.Hash(password),
                    CreatedAt          = joined
                };

                if (driverRole is not null)
                {
                    user.UserRoles.Add(new UserRole { Role = driverRole, AssignedAt = joined });
                }

                _context.Users.Add(user);
                existing.Add(user);
            }

            await _context.SaveChangesAsync(cancellationToken);

            _logger.LogInformation("Demo data: created {Count} demo driver(s).", missing.Count);
        }

        var pool = existing.Where(user => !user.IsDeleted).ToList();

        if (_settings.DemoIncludeAllDrivers)
        {
            var known = pool.Select(user => user.Id).ToHashSet();

            var everyone = await _context.Users
                .Where(user => user.UserRoles.Any(
                    userRole => userRole.Role.NormalizedName == RoleNames.EvDriver.ToUpperInvariant()))
                .Where(user => !known.Contains(user.Id))
                .ToListAsync(cancellationToken);

            pool.AddRange(everyone);

            _logger.LogInformation(
                "Demo data: {Count} other EV Driver(s) joined the demo history.", everyone.Count);
        }

        return pool.OrderBy(user => user.Id).ToList();
    }

    private async Task<Wallet> WalletAsync(int userId, decimal openingBalance, DateTime openedAtUtc, CancellationToken cancellationToken)
    {
        if (_wallets.TryGetValue(userId, out var known))
        {
            return known;
        }

        var wallet = await _context.Wallets.FirstOrDefaultAsync(candidate => candidate.UserId == userId, cancellationToken);

        if (wallet is null)
        {
            wallet           = Wallet.Open(openingBalance);
            wallet.UserId    = userId;
            wallet.CreatedAt = openedAtUtc;

            foreach (var payment in wallet.Payments)
            {
                payment.CreatedAt = openedAtUtc;
            }

            _context.Wallets.Add(wallet);
        }

        _wallets[userId] = wallet;

        return wallet;
    }

    private static bool Fits(ChargingBay bay, DateTime start, DateTime end, List<(DateTime Start, DateTime End)> taken)
    {
        var endsAtMidnight = end == start.Date.AddDays(1);

        if (end.Date != start.Date && !endsAtMidnight)
        {
            return false;
        }

        var startMinutes = (int)start.TimeOfDay.TotalMinutes;
        var endMinutes   = endsAtMidnight ? Charger.MinutesPerDay : (int)end.TimeOfDay.TotalMinutes;

        return bay.Charger.IsOpenBetween(startMinutes, endMinutes)
               && !taken.Any(slot => slot.Start < end && slot.End > start);
    }

    private static double HoursPerDay(ChargingBay bay) =>
        bay.Speed == ChargingSpeed.Fast ? 0.9
        : bay.Charger.Type == ChargerType.Home ? 1.2
        : 1.4;

    private static double Popularity(Charger charger) => 0.4 + (charger.Id * 37 % 100) / 100.0 * 1.2;

    private static DateTime ToUtc(DateTime stationTime) =>
        DateTime.SpecifyKind(stationTime, DateTimeKind.Local).ToUniversalTime();

    /// <summary>Back the other way: a stored timestamp read as the station's own clock.</summary>
    private static DateTime FromUtc(DateTime storedUtc) =>
        DateTime.SpecifyKind(storedUtc, DateTimeKind.Utc).ToLocalTime();

    private static void Stamp(Payment? payment, DateTime stationTime)
    {
        if (payment is not null)
        {
            payment.CreatedAt = ToUtc(stationTime);
        }
    }
}
