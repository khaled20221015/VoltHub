import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/formats.dart';
import '../../../core/spending.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/detail_line.dart';
import '../../auth/widgets/status_banner.dart';
import 'widgets/daily_spend_chart.dart';
import 'widgets/period_tiles.dart';
import 'widgets/station_spend_list.dart';
import 'widgets/spend_card.dart';

// What the EV Driver has spent on charging, as a chart.
//
//   ┌ TODAY ┬ THIS WEEK ┬ THIS MONTH ┐   ← tap one to change the chart
//   │ 9.85  │  54.50    │  120.35    │
//   └───────┴───────────┴────────────┘
//   a column per day, tap any one to read it
//   what it was made of: charging, fees, refunds, energy
//   where it went: a bar per station
//
// The three numbers are the point of the screen, so they sit at the top and
// are always visible. The chart under them shows the days behind whichever one
// is picked, which is how a driver goes from "I spent 120 this month" to
// "because of that one Saturday".
//
// All of it comes from a single GET /api/driver/spending. The API works the
// numbers out; this screen only slices the day rows it already has, so tapping
// between the three periods costs nothing.
class SpendingPage extends StatefulWidget {
  const SpendingPage({super.key});

  @override
  State<SpendingPage> createState() => _SpendingPageState();
}

class _SpendingPageState extends State<SpendingPage> {
  final _api = ApiClient.instance;

  DriverSpending? _spending;
  bool _loading = true;
  String? _error;

  /// Which of the three tiles the chart is showing. The month is the one a
  /// driver asks about most, so it starts there.
  SpendPeriod _period = SpendPeriod.month;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final spending = await _api.driverSpending();

      if (!mounted) return;

      setState(() {
        _spending = spending;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  /// The day rows behind the picked tile. Today is one column on its own,
  /// which is not much of a chart, so it shows the week around it with today
  /// at the end: the number above is still today's, the chart gives it context.
  List<DaySpend> _window(DriverSpending spending) => switch (_period) {
        SpendPeriod.today => spending.lastDays(7),
        SpendPeriod.week => spending.days
            .where((day) => !day.date.isBefore(spending.weekStart))
            .toList(),
        SpendPeriod.month => spending.days
            .where((day) => !day.date.isBefore(spending.monthStart))
            .toList(),
      };

  String _windowLabel(DriverSpending spending) => switch (_period) {
        SpendPeriod.today => 'The last 7 days',
        SpendPeriod.week => 'This week, from ${dateOf(spending.weekStart)}',
        SpendPeriod.month => 'This month, from ${dateOf(spending.monthStart)}',
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spending = _spending;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('My spending'),
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: c.outline)),
      ),
      body: _loading && spending == null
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
                  if (spending != null) ..._body(spending),
                ],
              ),
            ),
    );
  }

  List<Widget> _body(DriverSpending spending) {
    final c = context.colors;
    final cur = spending.currency;
    final window = _window(spending);

    return [
      PeriodTiles(
        spending: spending,
        picked: _period,
        onPick: (period) => setState(() => _period = period),
      ),
      const SizedBox(height: 18),

      SpendCard(
        title: _windowLabel(spending),
        child: DailySpendChart(days: window, currency: cur),
      ),
      const SizedBox(height: 14),

      // What this month's number is made of. The fee line matters: it is the
      // one part of a booking that never comes back, however early it ends.
      SpendCard(
        title: 'This month',
        child: Column(
          children: [
            DetailLine(label: 'Charging', value: money(spending.monthCharging, cur)),
            DetailLine(label: 'Booking fees', value: money(spending.monthFees, cur)),
            DetailLine(label: 'Total spent', value: money(spending.thisMonth, cur), bold: true),
            if (spending.monthRefunded > 0) ...[
              const SizedBox(height: 4),
              DetailLine(
                label: 'Came back to your wallet',
                value: money(spending.monthRefunded, cur),
                tone: c.success,
              ),
            ],
            Divider(height: 20, color: c.outline),
            DetailLine(
              label: 'Bookings',
              value: spending.monthSessions == 1 ? '1 booking' : '${spending.monthSessions} bookings',
            ),
            DetailLine(label: 'Energy', value: '${spending.monthEnergyKWh.toStringAsFixed(3)} kWh'),
            DetailLine(
              label: 'Average on a charging day',
              value: money(spending.averagePerActiveDay(window), cur),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),

      SpendCard(
        title: 'Where it went this month',
        child: StationSpendList(stations: spending.stations, currency: cur),
      ),
      const SizedBox(height: 14),

      Text(
        'Spending is what left your wallet and stayed gone: the booking fee, '
        'which is never refunded, plus the charging you were really billed for. '
        'Anything given back is not counted.',
        style: TextStyle(fontSize: 12.5, height: 1.5, color: c.muted),
      ),
    ];
  }
}
