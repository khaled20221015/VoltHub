

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/charging.dart';
import '../../core/formats.dart';
import '../../core/rating.dart';
import '../../core/wallet_store.dart';
import '../../theme/app_colors.dart';
import '../../widgets/detail_line.dart';
import '../auth/widgets/status_banner.dart';
import '../rating/rating_sheet.dart';
import '../rating/widgets/my_rating_line.dart';
import '../rating/widgets/rate_button.dart';
import 'widgets/battery_full_dialog.dart';
import 'widgets/battery_gauge.dart';
import 'widgets/disconnected_dialog.dart';
import 'widgets/meter_tiles.dart';
import 'widgets/session_receipt.dart';
import 'widgets/charging_header.dart';
import 'widgets/state_line.dart';

// The EV Driver's live charging screen, opened from a booking in My bookings.
//
// Two clocks drive it:
//
//   every 2 seconds    ask the API what the meter says   (_poll)
//   every 200 ms       carry that on by ourselves        (_tick)
//
// The second one is only so the numbers move smoothly between answers; the API
// stays the one that decides them, and every answer resets what the app shows.
// ChargingSession.tick does the carrying on, and it does nothing at all while
// the charger is unplugged, which is exactly what should happen: those seconds
// are free.
//
// When the API says the charger came out (awaitingDecision) the question goes
// up once. Plugging it back in answers it without the driver touching anything:
// the API clears awaitingDecision by itself and this page closes the dialog.
//
// Once the session is over the receipt shows, and under it "Rate this station"
// when the API says canRate (it really charged and is not rated yet).
class ChargingDetailsPage extends StatefulWidget {
  const ChargingDetailsPage({super.key, required this.bookingId});

  final int bookingId;

  @override
  State<ChargingDetailsPage> createState() => _ChargingDetailsPageState();
}

class _ChargingDetailsPageState extends State<ChargingDetailsPage> {
  static const _pollEvery = Duration(seconds: 2);
  static const _tickEvery = Duration(milliseconds: 200);

  final _api = ApiClient.instance;
  final _wallet = WalletStore.instance;

  Timer? _poll;
  Timer? _tick;

  /// The last answer from the API, and when it arrived on this phone. The
  /// meters are drawn from these two together, never from the answer alone.
  ChargingSession? _session;
  DateTime _syncedAt = DateTime.now();

  bool _loading = true;
  bool _busy = false;

  /// True while the question is on screen, so it is never put up twice.
  bool _asking = false;

  /// True once the driver has been told the battery is full, so they are told once.
  bool _toldBatteryFull = false;

  /// The rating given from this screen. The page stops reading the API once
  /// the session is over, so it remembers the answer itself.
  Rating? _rated;

  String? _error;

  @override
  void initState() {
    super.initState();

    _load();

    _poll = Timer.periodic(_pollEvery, (_) => _load(quiet: true));
    _tick = Timer.periodic(_tickEvery, (_) {
      // Nothing to redraw while the meter is not running.
      if (mounted && (_session?.isCharging ?? false)) setState(() {});
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  /// The meters as they stand right now: the last answer, carried on by the
  /// time that has passed on this phone since it arrived.
  ChargingSession? get _live =>
      _session?.tick(DateTime.now().difference(_syncedAt));

  // ---------------------------------------------------------------------------
  // Reading the meter
  // ---------------------------------------------------------------------------

  /// [quiet] is the polling timer: it must not flash a spinner or wipe the
  /// numbers off the screen every two seconds if the API blinks.
  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() => _loading = true);

    try {
      final session = await _api.chargingSession(widget.bookingId);

      if (!mounted) return;

      // A poll that left before the session ended can come back after it. Its
      // reading is older than the receipt, so it must not replace it.
      if (_session?.isFinished ?? false) return;

      setState(() {
        _session = session;
        _syncedAt = DateTime.now();
        _loading = false;
        if (!quiet) _error = null;
      });

      _handleDisconnect(session);
      _handleBatteryFull(session);
    } on ApiException catch (e) {
      if (!mounted) return;

      // A failed poll keeps the last good reading on screen: the charger has
      // not stopped just because one request did not get through.
      setState(() {
        _loading = false;
        if (!quiet || _session == null) _error = e.message;
      });
    }
  }

  /// Puts the question up when the charger comes out, and takes it away again
  /// when it goes back in before the driver has answered.
  void _handleDisconnect(ChargingSession session) {
    if (session.awaitingDecision && !_asking && !_busy) {
      _ask(session);
      return;
    }

    // Plugged back in, or answered somewhere else: the question is stale.
    if (!session.awaitingDecision && _asking) {
      _asking = false;
      Navigator.of(context).pop();
    }
  }

  /// Tells the driver their car is charged, once. Nobody asked for this and
  /// nobody has to answer it: the API stopped the session by itself the moment
  /// the meter reached a full battery, and this is how the driver finds out.
  Future<void> _handleBatteryFull(ChargingSession session) async {
    if (!session.batteryFull || _toldBatteryFull || _asking) return;

    _toldBatteryFull = true;

    // It is over, so there is nothing left to poll for.
    _poll?.cancel();
    _tick?.cancel();

    await BatteryFullDialog.show(context, session);
  }

  Future<void> _ask(ChargingSession session) async {
    _asking = true;

    final carryOn = await DisconnectedDialog.show(context, session);

    if (!mounted) return;

    // Null means the charger went back in and _handleDisconnect closed it.
    if (carryOn == null) {
      _asking = false;
      return;
    }

    _asking = false;

    if (carryOn) {
      await _continue();
    } else {
      await _end(askFirst: false);
    }
  }

  // ---------------------------------------------------------------------------
  // Answering
  // ---------------------------------------------------------------------------

  Future<void> _continue() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final session = await _api.continueCharging(widget.bookingId);

      if (!mounted) return;

      setState(() {
        _session = session;
        _syncedAt = DateTime.now();
        _busy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  /// Ends the session: the station switches the bay's lamp off and whatever was
  /// not charged for goes back to the wallet. [askFirst] is false when the
  /// driver has just answered "no" to the disconnect question, because they
  /// have already been asked once.
  Future<void> _end({bool askFirst = true}) async {
    final session = _live;
    if (session == null) return;

    if (askFirst) {
      final sure = await _confirmEnd(session);
      if (sure != true || !mounted) return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final ended = await _api.endCharging(widget.bookingId);

      if (!mounted) return;

      if (ended.walletBalanceAfter != null) {
        _wallet.setBalance(ended.walletBalanceAfter!);
      }

      // Nothing moves any more, so stop asking.
      _poll?.cancel();
      _tick?.cancel();

      setState(() {
        _session = ended;
        _syncedAt = DateTime.now();
        _busy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<bool?> _confirmEnd(ChargingSession session) {
    final c = context.colors;
    final cur = session.currency;

    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End charging?'),
        content: Text(
          'You charged ${session.energyLabel} in ${session.chargingTimeLabel}.\n\n'
          'You pay for ${session.billableMinutes} min of your ${session.durationBookingMinutes} min slot, '
          'and ${money(session.refundIfEndedNow, cur)} goes back to your wallet. '
          'The booking fee ${money(session.bookingFee, cur)} is not refunded.\n\n'
          'The bay will be switched off and the rest of your slot freed for someone else.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep charging'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: c.danger),
            child: const Text('End charging'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Rating the station after the session
  // ---------------------------------------------------------------------------

  Future<void> _rate(ChargingSession session) async {
    final rating = await RatingSheet.show(
      context,
      title: 'Rate ${session.chargerName}',
      subtitle: 'How was charging here? Other drivers will see your rating.',
      hint: 'Anything to add? (optional) e.g. easy to find, fast, cable was damaged…',
      send: (stars, comment) => _api.rateStation(bookingId: session.bookingId, stars: stars, comment: comment),
    );

    if (rating != null && mounted) setState(() => _rated = rating);
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final session = _live;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('Charging'),
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: c.outline)),
      ),
      body: _loading && session == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              color: c.primary,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                    20, 16, 20, 28 + MediaQuery.viewPaddingOf(context).bottom),
                children: [
                  if (_error != null) ...[
                    StatusBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
                    const SizedBox(height: 14),
                  ],
                  if (session != null) ..._body(session),
                ],
              ),
            ),
    );
  }

  List<Widget> _body(ChargingSession session) {
    final c = context.colors;
    final cur = session.currency;

    return [
      ChargingHeader(session: session),
      const SizedBox(height: 18),

      // The battery, the state line, then the two meters. In that order,
      // because the picture answers "is it charging?" before any number does.
      Center(
        child: BatteryGauge(
          percent: session.batteryPercent,
          charging: session.isCharging,
          paused: session.awaitingDecision,
        ),
      ),
      const SizedBox(height: 16),

      StateLine(session: session),
      const SizedBox(height: 18),

      if (session.isFinished) ...[
        SessionReceipt(session: session),
        if ((_rated ?? session.myRating) != null) ...[
          const SizedBox(height: 14),
          MyRatingLine(rating: (_rated ?? session.myRating)!),
        ] else if (session.canRate) ...[
          const SizedBox(height: 14),
          RateButton(label: 'Rate this station', onPressed: () => _rate(session)),
        ],
        const SizedBox(height: 14),

        // The session is over, so there is a clear way on from the receipt.
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Back to my bookings'),
          ),
        ),
      ] else ...[
        MeterTiles(session: session),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.outline),
          ),
          child: Column(
            children: [
              DetailLine(label: 'Charging time', value: session.chargingTimeLabel),
              DetailLine(
                label: 'You pay for',
                value: '${session.billableMinutes} min of ${session.durationBookingMinutes}',
              ),
              DetailLine(
                label: 'Back if you end now',
                value: money(session.refundIfEndedNow, cur),
                tone: c.success,
              ),
              Divider(height: 18, color: c.outline),
              DetailLine(label: 'Paid up front', value: money(session.totalCharged, cur)),
              DetailLine(
                label: 'Rate',
                value: '${session.powerLabel} · ${money(session.pricePerKWh, cur)}/kWh',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // The driver may stop whenever they like, not only after a disconnect.
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: _busy ? null : () => _end(),
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.stop_circle_outlined, size: 20),
            label: Text(_busy ? 'Ending…' : 'End charging'),
          ),
        ),
        const SizedBox(height: 10),

        Text(
          'You are charged only for the minutes power is really going into your car. '
          'Unplug it and both meters stop.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, height: 1.45, color: c.muted),
        ),
      ],
    ];
  }
}
