import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/booking.dart';
import '../../core/formats.dart';
import '../../core/wallet_store.dart';
import '../../theme/app_colors.dart';
import '../auth/widgets/status_banner.dart';
import '../charging/charging_details_page.dart';
import '../rating/rating_sheet.dart';
import 'widgets/booking_card.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  final _api = ApiClient.instance;
  final _wallet = WalletStore.instance;

  List<Booking> _bookings = const [];
  bool _loading = true;

  /// The id of the booking being cancelled right now, or null.
  int? _cancelling;

  String? _error;
  String? _done;

  /// Keeps a running booking's card in step with the station: the charging
  /// dot, and above all the red line when somebody unplugs the charger.
  /// Without it the driver would only ever see that on the charging screen.
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _load();

    _refresh = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_cancelling == null && _bookings.any((booking) => booking.isLive && booking.isMetered)) {
        _load(quiet: true);
      }
    });
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  /// Asks the API for the bookings. Runs when the page opens, on pull down,
  /// and after a cancel.
  /// [quiet] is the five second refresh: it must not flash a spinner or wipe
  /// the list off the screen if one request does not get through.
  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final bookings = await _api.myBookings();

      if (!mounted) return;

      setState(() {
        _bookings = bookings;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || quiet) return;

      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  /// Opens the live charging screen, then reloads: the driver may have ended
  /// the session there, which changes the money on this card.
  Future<void> _openCharging(Booking booking) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChargingDetailsPage(bookingId: booking.id)),
    );

    if (mounted) _load();
  }

  // ---------------------------------------------------------------------------
  // Rating the station, once the session is over and really charged.
  // ---------------------------------------------------------------------------

  Future<void> _rate(Booking booking) async {
    final rating = await RatingSheet.show(
      context,
      title: 'Rate ${booking.chargerName}',
      subtitle: '${dateOf(booking.start)} · ${dateTimeToClock(booking.start)} – ${dateTimeToClock(booking.end)}\n'
          'How was charging here? Other drivers will see your rating.',
      hint: 'Anything to add? (optional) e.g. easy to find, fast, cable was damaged…',
      send: (stars, comment) => _api.rateStation(bookingId: booking.id, stars: stars, comment: comment),
    );

    if (rating == null || !mounted) return;

    setState(() => _done = 'Thanks! Your rating of ${booking.chargerName} was saved.');

    _load(quiet: true);
  }

  // ---------------------------------------------------------------------------
  // Cancelling: show what comes back, then ask the API.
  // ---------------------------------------------------------------------------

  Future<void> _cancel(Booking booking) async {
    final preview = booking.cancelPreview();

    String cost(double v) => money(v, booking.currency);

    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text(
          '${booking.chargerName}\n'
          '${dateTimeToClock(booking.start)} – ${dateTimeToClock(booking.end)}\n\n'
          '${preview.usedMinutes == 0 ? 'Nothing has charged yet, so nothing is charged for.' : '${preview.usedMinutes} min of charging is kept: ${cost(preview.usedCost)}.'}\n'
          'Only the booking fee ${cost(preview.feeKept)} is not refunded.\n\n'
          'Back to your wallet: ${cost(preview.refund)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: context.colors.danger),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );

    if (sure != true || !mounted) return;

    setState(() {
      _cancelling = booking.id;
      _error = null;
      _done = null;
    });

    try {
      final cancelled = await _api.cancelBooking(booking.id);

      if (!mounted) return;

      if (cancelled.walletBalanceAfter != null) {
        _wallet.setBalance(cancelled.walletBalanceAfter!);
      }

      setState(() {
        _cancelling = null;
        _done = '${cost(cancelled.refundAmount)} went back to your wallet.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _cancelling = null;
        _error = e.message;
      });
    }

    _load();
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('My bookings'),
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: c.outline)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: c.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 18, 20, 28 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            if (_error != null) ...[
              StatusBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
              const SizedBox(height: 14),
            ],
            if (_done != null) ...[
              StatusBanner(
                message: _done!,
                tone: StatusTone.success,
                onDismiss: () => setState(() => _done = null),
              ),
              const SizedBox(height: 14),
            ],

            if (_loading && _bookings.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_bookings.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Center(
                  child: Text('No bookings yet.', style: TextStyle(color: c.muted)),
                ),
              )
            else
              for (final booking in _bookings) ...[
                BookingCard(
                  booking: booking,
                  busy: _cancelling == booking.id,
                  onCancel: booking.canCancel && _cancelling == null ? () => _cancel(booking) : null,
                  onOpenCharging: booking.isLive && booking.isMetered ? () => _openCharging(booking) : null,
                  onRate: booking.canRate ? () => _rate(booking) : null,
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}
