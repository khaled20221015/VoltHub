import 'package:flutter/material.dart';

import '../../../core/booking.dart';
import '../../../core/formats.dart';
import '../../../core/wallet_store.dart';
import '../../../theme/app_colors.dart';
import '../../wallet/wallet_page.dart';
import '../station_formats.dart';

// The last step before booking: everything that was picked, on one sheet,
// with what it costs. "Confirm booking" closes the sheet with true, and the
// page then sends the booking to the API.
//
//   Confirm your booking
//   Station     Abdali Boulevard Charging Hub
//   Bay         Bay 1 · Fast · 60 kW
//   Date        Tue 15 Sep 2026
//   Start       10:00
//   End         11:00
//   Duration    1 h
//   ─────────────────────────────
//   Total                 72.50 JOD
//
// When the wallet holds less than the total, the button turns into "Top up"
// and opens the wallet. The sheet listens to WalletStore, so it notices the
// new balance by itself when the driver comes back.
//
// Used by: StationDetailsPage.
class BookingSummarySheet extends StatelessWidget {
  const BookingSummarySheet({
    super.key,
    required this.station,
    required this.bay,
    required this.date,
    required this.start,
    required this.minutes,
    required this.quote,
    required this.currency,
  });

  final String station;
  final BayAvailability bay;

  /// Midnight of the day booked.
  final DateTime date;

  /// Minutes past midnight.
  final int start;
  final int minutes;

  final BookingQuote quote;
  final String currency;

  /// Opens the sheet over [context]. True when the driver pressed "Confirm booking".
  static Future<bool?> show(
    BuildContext context, {
    required String station,
    required BayAvailability bay,
    required DateTime date,
    required int start,
    required int minutes,
    required BookingQuote quote,
    required String currency,
  }) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => BookingSummarySheet(
          station: station,
          bay: bay,
          date: date,
          start: start,
          minutes: minutes,
          quote: quote,
          currency: currency,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wallet = WalletStore.instance;

    final rows = <(String, String)>[
      ('Station', station),
      ('Bay', '${bay.label} · ${bay.speedLabel} · ${bay.powerLabel}'),
      ('Date', fullDate(date)),
      ('Start', minutesToClock24(start)),
      ('End', minutesToClock24(start + minutes)),
      ('Duration', durationLabel(minutes)),
    ];

    return Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(22, 12, 22, 20 + MediaQuery.viewPaddingOf(context).bottom),
      child: SingleChildScrollView(
        child: ListenableBuilder(
          listenable: wallet,
          builder: (context, _) {
            // Null when the wallet covers it, or has not loaded yet: the API
            // checks the balance again either way.
            final shortfall = wallet.isLoaded ? quote.shortfall(wallet.balance) : null;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.outlineStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Confirm your booking', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Check the details below, then confirm.',
                  style: TextStyle(fontSize: 13, color: c.muted),
                ),
                const SizedBox(height: 16),

                Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.outline),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < rows.length; i++)
                        _Row(label: rows[i].$1, value: rows[i].$2, divider: i > 0),
                      _Row(
                        label: 'Total',
                        value: money(quote.totalCost, currency),
                        divider: true,
                        strong: true,
                        detail: '${money(quote.estimatedCost, currency)} charging + '
                            '${money(quote.bookingFee, currency)} booking fee, from your wallet',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                Text(
                  !wallet.isLoaded
                      ? 'Checking your wallet…'
                      : shortfall == null
                          ? 'Wallet balance: ${money(wallet.balance, currency)}'
                          : 'Wallet balance: ${money(wallet.balance, currency)}. '
                              'Top up ${money(shortfall, currency)} to book this.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: shortfall == null ? c.muted : c.danger,
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.ink,
                            side: BorderSide(color: c.outlineStrong),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Back'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: shortfall == null
                              ? () => Navigator.of(context).pop(true)
                              : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => const WalletPage(returnAfterTopUp: true)),
                                  ),
                          icon: Icon(
                            shortfall == null
                                ? Icons.event_available_outlined
                                : Icons.account_balance_wallet_outlined,
                            size: 19,
                          ),
                          label: Text(shortfall == null ? 'Confirm booking' : 'Top up'),
                          style: FilledButton.styleFrom(
                            backgroundColor: c.primary,
                            foregroundColor: c.onPrimary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One line of the summary: a label on the left, the value on the right.
class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.divider,
    this.strong = false,
    this.detail,
  });

  final String label;
  final String value;

  /// A line above this row, between it and the one before.
  final bool divider;

  /// Bigger and in the brand colour, for the total.
  final bool strong;

  /// A small line under the value.
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        border: divider ? Border(top: BorderSide(color: c.outline)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 84,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
                    color: strong ? c.ink : c.muted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: strong ? 17 : 14.5,
                    fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                    color: strong ? c.primary : c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          if (detail != null) ...[
            const SizedBox(height: 3),
            Text(
              detail!,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 12, color: c.muted),
            ),
          ],
        ],
      ),
    );
  }
}
