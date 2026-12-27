import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/owner.dart';
import '../../../theme/app_colors.dart';
import '../../auth/widgets/status_banner.dart';
import '../owner_formats.dart';
import 'widgets/busy_hours_chart.dart';
import 'widgets/earnings_bar_chart.dart';

// =============================================================================
// DashboardPage — what each station and home earned this month.
// =============================================================================
//
// Opened from "Dashboard", right under "Earnings" on the Station Owner's home
// screen. That item only appears for an owner running 5 or more approved
// stations and homes, and the API refuses the dashboard to anyone else.
//
//   Earnings this month                          1 – 14 Sep 2026
//   6,707.04 JOD                                  ← all places together
//   232 bookings
//   [⚡] Stations 6,047.73 JOD   [⌂] Homes 659.31 JOD
//
//   Earnings by place          EarningsBarChart   widgets/earnings_bar_chart.dart
//   Busy hours                 BusyHoursChart     widgets/busy_hours_chart.dart
//
// Earnings are the charging cost paid into the owner's wallet when a booking
// ends, or the used part when a driver cancels. The booking fee belongs to the
// platform, so it is not counted. The total matches the Earnings wallet.
//
// Where the data comes from:
//
//   ApiClient.ownerDashboard  ->  GET /api/owner/dashboard  ->  OwnerService (API)
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  OwnerDashboard? _dashboard;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final dashboard = await ApiClient.instance.ownerDashboard();

      if (!mounted) return;

      setState(() {
        _dashboard = dashboard;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dashboard = _dashboard;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('Dashboard'),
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
          padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            if (_error != null) ...[
              StatusBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
              const SizedBox(height: 14),
            ],

            if (dashboard == null && _loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (dashboard != null) ...[
              _Total(dashboard: dashboard),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Earnings by place',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text('Highest first', style: TextStyle(fontSize: 12.5, color: c.muted)),
                    const SizedBox(height: 16),
                    EarningsBarChart(places: dashboard.places, currency: dashboard.currency),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Text(
                'Charging revenue paid into your wallet when a booking ends. '
                'The booking fee goes to VoltHub and is not counted here.',
                style: TextStyle(fontSize: 12.5, height: 1.5, color: c.muted),
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Busy hours',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Bays in use at each hour on an average day this month. Tap a column to read it.',
                      style: TextStyle(fontSize: 12.5, height: 1.45, color: c.muted),
                    ),
                    const SizedBox(height: 14),
                    BusyHoursChart(busyHours: dashboard.busyHours, totalBays: dashboard.totalBays),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The month's total, and how it splits between stations and homes.
class _Total extends StatelessWidget {
  const _Total({required this.dashboard});

  final OwnerDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = dashboard.currency;

    Widget part(IconData icon, String label, double value) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: c.muted),
            const SizedBox(width: 5),
            Text('$label ', style: TextStyle(fontSize: 13.5, color: c.muted)),
            Text(
              '${amount(value)} $currency',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.inkSoft),
            ),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                'Earnings this month',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.inkSoft),
              ),
            ),
            Text(dayRange(dashboard.from, dashboard.to), style: TextStyle(fontSize: 12.5, color: c.muted)),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${amount(dashboard.totalEarnings)} $currency',
          style: TextStyle(fontSize: 34, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: c.ink),
        ),
        const SizedBox(height: 2),
        Text(bookingsLabel(dashboard.totalBookings), style: TextStyle(fontSize: 13.5, color: c.muted)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 20,
          runSpacing: 6,
          children: [
            part(Icons.ev_station_rounded, 'Stations', dashboard.stationsEarnings),
            part(Icons.home_rounded, 'Homes', dashboard.homesEarnings),
          ],
        ),
      ],
    );
  }
}
