namespace VoltHub.Domain.Constants;

// When a station owner's earnings leave VoltHub for their own bank account.
//
// Every finished booking pays the owner straight into their VoltHub wallet, so
// without a settlement that wallet would only ever grow: two months of a busy
// station would put thousands of dinars in it and push it past
// Wallet.MaxBalance. Real platforms sweep the money out on a cycle instead, and
// so does VoltHub: once a week the whole balance is transferred out and the
// wallet starts filling again. What an owner sees in Earnings is therefore the
// money earned since the last transfer, not since the day they joined.
//
// Saturday is the first day of the week in Jordan, the same day the driver's
// spending chart starts from, and 02:00 is a quiet hour for a bank run.
public static class PayoutPolicy
{
    public const DayOfWeek Day = DayOfWeek.Saturday;

    public const int Hour = 2;

    /// <summary>The settlement moment of the week <paramref name="moment"/> falls in.</summary>
    public static DateTime TransferOfWeek(DateTime moment)
    {
        var daysSince = ((int)moment.DayOfWeek - (int)Day + 7) % 7;

        return moment.Date.AddDays(-daysSince).AddHours(Hour);
    }

    /// <summary>
    /// The settlement moments from <paramref name="from"/> up to <paramref name="until"/>,
    /// oldest first. A transfer that has not come round yet is not included.
    /// </summary>
    public static IEnumerable<DateTime> TransfersBetween(DateTime from, DateTime until)
    {
        var transfer = TransferOfWeek(from);

        if (transfer < from)
        {
            transfer = transfer.AddDays(7);
        }

        for (; transfer <= until; transfer = transfer.AddDays(7))
        {
            yield return transfer;
        }
    }
}
