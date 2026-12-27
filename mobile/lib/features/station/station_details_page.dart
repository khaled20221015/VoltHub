import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/booking.dart';
import '../../core/charger.dart';
import '../../core/formats.dart';
import '../../core/wallet_store.dart';
import '../../theme/app_colors.dart';
import '../auth/login_page.dart';
import '../auth/widgets/status_banner.dart';
import '../booking/my_bookings_page.dart';
import '../rating/ratings_panel.dart';
import 'station_formats.dart';
import 'widgets/bay_card.dart';
import 'widgets/booking_bar.dart';
import 'widgets/booking_code_sheet.dart';
import 'widgets/booking_summary_sheet.dart';
import 'widgets/day_picker.dart';
import 'widgets/drivers_only_card.dart';
import 'widgets/duration_picker.dart';
import '../../widgets/section_title.dart';
import 'widgets/sign_in_card.dart';
import 'widgets/start_time_picker.dart';
import 'widgets/station_info_card.dart';

// =============================================================================
// StationDetailsPage — one station, its bays, and booking one of them.
// =============================================================================
//
// Opened from the map by tapping a pin or a row, for everyone, but only an
// EV Driver can book: booking is how a bay gets switched on, and only drivers
// charge cars. Signed out, the page asks to sign in; signed in as an Admin or
// a Station Owner, it shows the station and its bays with a note instead.
//
// The driver picks four things, top to bottom:
//
//   1. the day      Today, Tomorrow, ...
//   2. the bay      only a bay with free time that day can be picked
//   3. how long     15 min up to 4 h
//   4. the start    only a time where the whole booking fits
//
// then reads the summary, confirms, and gets a "Booking confirmed" message.
// At a station with a keypad (a bay wired to the ESP32 board) that message is
// a sheet with the 6 digit code to type at the station.
//
// How the pieces fit:
//
//   StationDetailsPage         this file: loads the day, keeps the picks, books
//   ├─ StationInfoCard         widgets/station_info_card.dart   name, hours, address
//   │  └─ DirectionsButton     widgets/directions_button.dart   the way there, in Google Maps
//   ├─ RatingsPanel            ../rating/ratings_panel.dart     what drivers rated it (everyone)
//   ├─ SignInCard              widgets/sign_in_card.dart        signed out only
//   ├─ DriversOnlyCard         widgets/drivers_only_card.dart   Admin and Station Owner only
//   ├─ DayPicker               widgets/day_picker.dart          1. the day
//   ├─ BayCard (one per bay)   widgets/bay_card.dart            2. now, and free from – to
//   ├─ DurationPicker          widgets/duration_picker.dart     3. how long
//   ├─ StartTimePicker         widgets/start_time_picker.dart   4. the start
//   └─ BookingBar              widgets/booking_bar.dart         fixed at the bottom
//      ├─ BookingSummarySheet  widgets/booking_summary_sheet.dart  check and confirm
//      └─ BookingCodeSheet     widgets/booking_code_sheet.dart     the keypad code, after booking
//
// Where the data comes from:
//
//   ApiClient.availability    GET  /api/bookings/availability   free windows for every bay
//   ApiClient.createBooking   POST /api/bookings                 the booking itself
//
// The API works out from when to when each bay is free (BookingSchedule.cs).
// This page turns those windows into start times for the length picked
// (core/booking.dart). The API checks the booking again before it takes any
// money, so two drivers can never hold the same bay at the same time.
class StationDetailsPage extends StatefulWidget {
  const StationDetailsPage({super.key, required this.charger});

  /// The station as the map already has it, so the top of the page shows at once.
  final Charger charger;

  @override
  State<StationDetailsPage> createState() => _StationDetailsPageState();
}

class _StationDetailsPageState extends State<StationDetailsPage> {
  final _api = ApiClient.instance;
  final _wallet = WalletStore.instance;

  /// The API's answer for the day picked. Null until the first one arrives.
  ChargerAvailability? _day;

  bool _loading = false;
  bool _booking = false;
  String? _error;

  // The four picks.
  int _dayOffset = 0;
  int? _bayId;
  int _minutes = 60;
  int? _start;

  @override
  void initState() {
    super.initState();
    if (_canBook) _loadEverything();
  }

  /// Signed in as an EV Driver. Nobody else is offered booking, so for them
  /// the free times and the wallet are never asked for.
  bool get _canBook => _api.session?.user.isEvDriver ?? false;

  void _loadEverything() {
    _wallet.refresh();
    _load();
  }

  /// The bay picked, as it is in the latest answer.
  BayAvailability? get _bay {
    for (final bay in _day?.bays ?? const <BayAvailability>[]) {
      if (bay.bayId == _bayId) return bay;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Loading
  // ---------------------------------------------------------------------------

  /// Asks the API about the day picked. Runs when the page opens, when the
  /// day changes, on pull down, and after booking so the new booking shows.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    // The first time there is no "today" yet: the date is left out and the
    // API answers for today on the station's own clock.
    final today = _day?.today;

    try {
      final day = await _api.availability(
        chargerId: widget.charger.id,
        date: today == null ? null : DateTime(today.year, today.month, today.day + _dayOffset),
      );

      if (!mounted) return;

      setState(() {
        _day = day;
        _loading = false;
        _dropPicksThatNoLongerFit(day);
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  /// New free times arrived: keep every pick that still works, drop the rest.
  void _dropPicksThatNoLongerFit(ChargerAvailability day) {
    final bookable = day.availableBays;

    // A bay with no free time that day cannot stay picked. When exactly one
    // bay can be booked there is nothing to choose, so it is picked already.
    if (bookable.every((bay) => bay.bayId != _bayId)) {
      _bayId = bookable.length == 1 ? bookable.single.bayId : null;
    }

    final choices = day.durationChoices;
    if (choices.isNotEmpty && !choices.contains(_minutes)) {
      _minutes = choices.contains(60) ? 60 : choices.first;
    }

    final bay = _bay;
    final start = _start;
    if (bay == null || start == null || !day.fits(bay, start, _minutes)) {
      _start = null;
    }
  }

  // ---------------------------------------------------------------------------
  // Picking. Taps are ignored while a booking is on its way.
  // ---------------------------------------------------------------------------

  void _pickDay(int offset) {
    if (_booking || offset == _dayOffset) return;

    setState(() {
      _dayOffset = offset;
      _start = null;
    });

    _load();
  }

  void _pickBay(BayAvailability bay) {
    if (_booking) return;

    setState(() {
      _bayId = bay.bayId;
      _dropStartIfItNoLongerFits();
    });
  }

  void _pickDuration(int minutes) {
    if (_booking) return;

    setState(() {
      _minutes = minutes;
      _dropStartIfItNoLongerFits();
    });
  }

  void _pickStart(int start) {
    if (_booking) return;

    setState(() => _start = start);
  }

  /// 10:30 was picked for 30 minutes, then 2 hours: if 2 hours from 10:30
  /// runs into a booking, the start has to be picked again.
  void _dropStartIfItNoLongerFits() {
    final day = _day;
    final bay = _bay;
    final start = _start;

    if (day != null && bay != null && start != null && !day.fits(bay, start, _minutes)) {
      _start = null;
    }
  }

  // ---------------------------------------------------------------------------
  // Signing in, checking the summary, booking
  // ---------------------------------------------------------------------------

  Future<void> _signIn() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LoginPage(returnWhenSignedIn: true)),
    );

    if (!mounted) return;

    setState(() {});

    if (_canBook) _loadEverything();
  }

  /// Shows the summary sheet, and books when the driver confirms.
  Future<void> _review() async {
    final day = _day;
    final bay = _bay;
    final start = _start;

    if (day == null || bay == null || start == null) return;

    final confirmed = await BookingSummarySheet.show(
      context,
      station: day.chargerName,
      bay: bay,
      date: day.date,
      start: start,
      minutes: _minutes,
      quote: day.quote(bay, _minutes),
      currency: day.currency,
    );

    if (confirmed == true && mounted) await _book(day, bay, start, _minutes);
  }

  Future<void> _book(ChargerAvailability day, BayAvailability bay, int start, int minutes) async {
    // Taken now: the message's button may be tapped after this page is closed.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    // The message is dark on a light screen and light on a dark one, so its
    // tick takes the green from the other palette to stand out.
    final tickColour = Theme.of(context).brightness == Brightness.dark
        ? AppColors.light.success
        : AppColors.dark.success;

    setState(() {
      _booking = true;
      _error = null;
    });

    try {
      // DateTime turns minute 1440 into midnight of the next day, which is
      // what the API expects for a booking that ends at 24:00.
      final booking = await _api.createBooking(
        bayId: bay.bayId,
        start: DateTime(day.date.year, day.date.month, day.date.day, 0, start),
        end: DateTime(day.date.year, day.date.month, day.date.day, 0, start + minutes),
      );

      if (!mounted) return;

      if (booking.walletBalanceAfter != null) {
        _wallet.setBalance(booking.walletBalanceAfter!);
      }

      setState(() {
        _booking = false;
        _start = null;
      });

      // A bay with a keypad: the driver needs the code at the station, so it
      // gets a sheet that stays until they close it. The day is drawn again
      // behind it.
      if (booking.hasAccessCode) {
        final reload = _load();
        await BookingCodeSheet.show(context, booking: booking);
        await reload;
        return;
      }

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 6),
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: tickColour, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Booking confirmed: ${bay.label}, ${fullDate(day.date)}, '
                    '${minutesToClock24(start)} – ${minutesToClock24(start + minutes)}',
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: 'My bookings',
              onPressed: () => navigator.push(
                MaterialPageRoute<void>(builder: (_) => const MyBookingsPage()),
              ),
            ),
          ),
        );

      // Draw the day again: the time just booked drops out of the start times.
      await _load();
    } on ApiException catch (e) {
      // Another driver may have taken that time a moment ago. Draw the day as
      // it is now, then say what went wrong.
      await _load();

      if (!mounted) return;

      setState(() {
        _booking = false;
        _error = e.message;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final signedIn = _api.isSignedIn;
    final canBook = _canBook;
    final day = _day;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(widget.charger.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: c.outline)),
        // A thin line under the title while a new day loads. Always 2 high,
        // so the page does not jump when it appears.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: _loading && day != null
              ? const LinearProgressIndicator(minHeight: 2)
              : const SizedBox(height: 2),
        ),
      ),
      bottomNavigationBar: canBook && day != null && day.availableBays.isNotEmpty
          ? _buildBar(day)
          : null,
      body: RefreshIndicator(
        onRefresh: canBook ? _load : () async {},
        color: c.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            // Whoever cannot book sees the bays listed here instead.
            StationInfoCard(charger: widget.charger, showBays: !canBook),
            const SizedBox(height: 22),

            // What drivers said after charging here. Open to everyone, signed in or not.
            RatingsPanel(
              title: 'Driver ratings',
              load: () => _api.stationRatings(widget.charger.id),
              emptyText: 'No ratings yet. Drivers can rate a station after they charge here.',
            ),
            const SizedBox(height: 22),

            if (!signedIn)
              SignInCard(onSignIn: _signIn)
            else if (!canBook)
              DriversOnlyCard(role: _api.session!.user.roles.join(', '))
            else ...[
              if (_error != null) ...[
                StatusBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
                const SizedBox(height: 16),
              ],
              if (day != null)
                ..._buildBooking(context, day)
              else if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Center(
                  child: TextButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try again'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBooking(BuildContext context, ChargerAvailability day) {
    final bay = _bay;
    final when = dayInSentence(day.today, _dayOffset);
    final available = day.availableBays;
    final unavailable = day.unavailableBays;

    return [
      // 1. The day
      const SectionTitle('Day'),
      const SizedBox(height: 10),
      DayPicker(
        today: day.today,
        daysAhead: day.maxDaysAhead,
        selected: _dayOffset,
        onPick: _pickDay,
      ),
      const SizedBox(height: 24),

      // 2. The bay: the ones that can be booked that day, then the rest
      SectionTitle('Available bays', note: '${available.length} of ${day.bays.length}'),
      const SizedBox(height: 10),
      if (available.isEmpty)
        _Note('No bay has free time $when. Try another day.')
      else
        for (final each in available) ...[
          BayCard(
            bay: each,
            currency: day.currency,
            when: when,
            selected: each.bayId == _bayId,
            onTap: () => _pickBay(each),
          ),
          const SizedBox(height: 8),
        ],

      if (unavailable.isNotEmpty) ...[
        const SizedBox(height: 14),
        SectionTitle('Not available $when', note: '${unavailable.length}'),
        const SizedBox(height: 10),
        for (final each in unavailable) ...[
          BayCard(
            bay: each,
            currency: day.currency,
            when: when,
            selected: false,
            onTap: null,
          ),
          const SizedBox(height: 8),
        ],
      ],
      const SizedBox(height: 16),

      if (bay != null) ...[
        // 3. How long
        const SectionTitle('How long'),
        const SizedBox(height: 10),
        DurationPicker(
          choices: day.durationChoices,
          selected: _minutes,
          fitsSomewhere: (minutes) => day.startTimes(bay, minutes).isNotEmpty,
          onPick: _pickDuration,
        ),
        const SizedBox(height: 24),

        // 4. The start
        SectionTitle('Start time', note: '${bay.label} · ${durationLabel(_minutes)}'),
        const SizedBox(height: 10),
        StartTimePicker(
          day: day,
          bay: bay,
          minutes: _minutes,
          when: when,
          selected: _start,
          onPick: _pickStart,
        ),
      ] else if (available.isNotEmpty)
        const _Note('Pick a bay above to see how long you can book and when.'),
    ];
  }

  Widget _buildBar(ChargerAvailability day) {
    final bay = _bay;
    final start = _start;
    final dayLabel = dayChipLabel(day.today, _dayOffset);

    return BookingBar(
      title: bay == null ? dayLabel : '${bay.label} · $dayLabel',
      detail: bay == null
          ? 'Pick a bay, then a start time'
          : start == null
              ? 'Pick a start time'
              : '${minutesToClock24(start)} – ${minutesToClock24(start + _minutes)} · ${durationLabel(_minutes)}',
      busy: _booking,
      onReview: bay != null && start != null ? _review : null,
    );
  }
}

/// A short grey sentence where a section has nothing to show yet.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.outline),
      ),
      child: Text(text, style: TextStyle(fontSize: 13.5, height: 1.4, color: c.inkSoft)),
    );
  }
}
