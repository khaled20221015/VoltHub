import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../profile/profile_page.dart';
import '../home/home_menu_page.dart';
import '../map/add_charger_page.dart';
import '../map/map_page.dart';
import '../wallet/wallet_page.dart';
import 'dashboard/dashboard_page.dart';
import 'sessions/rate_drivers_page.dart';
import 'status/my_station_status_page.dart';

// The Station Owner's home screen. "Dashboard" sits right under "Earnings",
// and only for an owner with 5 or more approved stations and homes: the API
// says so in GET /api/owner/status (dashboardUnlocked), so the rule lives in
// one place. Until that answer arrives, the item simply is not there.
class StationOwnerHomePage extends StatefulWidget {
  const StationOwnerHomePage({super.key});

  @override
  State<StationOwnerHomePage> createState() => _StationOwnerHomePageState();
}

class _StationOwnerHomePageState extends State<StationOwnerHomePage> {
  bool _dashboardUnlocked = false;

  @override
  void initState() {
    super.initState();
    _checkDashboard();
  }

  /// Asks the API whether this owner runs enough places for the dashboard.
  Future<void> _checkDashboard() async {
    try {
      final status = await ApiClient.instance.ownerStatus();

      if (mounted) setState(() => _dashboardUnlocked = status.dashboardUnlocked);
    } on ApiException {
      // No answer, no dashboard item. The rest of the screen works as before.
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

    // A place may have been added or approved meanwhile.
    if (mounted) _checkDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return HomeMenuPage(
      sectionLabel: 'Manage',
      items: [
        HomeMenuItem(
          icon: Icons.person_outline_rounded,
          title: 'My profile',
          subtitle: 'Your account and role',
          onTap: () => _open(const ProfilePage()),
        ),
        HomeMenuItem(
          icon: Icons.travel_explore_outlined,
          title: 'Search for station',
          subtitle: 'See every charger on the map',
          onTap: () => _open(const MapPage()),
        ),
        HomeMenuItem(
          icon: Icons.add_location_alt_outlined,
          title: 'Add station',
          subtitle: 'Register a new charging place',
          onTap: () => _open(const AddChargerPage()),
        ),
        HomeMenuItem(
          icon: Icons.ev_station_outlined,
          title: 'My station status',
          subtitle: 'Every charger you run, live',
          onTap: () => _open(const MyStationStatusPage()),
        ),
        HomeMenuItem(
          icon: Icons.star_outline_rounded,
          title: 'Rate drivers',
          subtitle: 'Finished charging at your places',
          onTap: () => _open(const RateDriversPage()),
        ),
        HomeMenuItem(
          icon: Icons.payments_outlined,
          title: 'Earnings',
          subtitle: 'Charging revenue paid to your wallet',
          onTap: () => _open(
            const WalletPage(
              title: 'Earnings',
              caption: 'Charging revenue from your stations',
              canTopUp: false,
            ),
          ),
        ),
        if (_dashboardUnlocked)
          HomeMenuItem(
            icon: Icons.bar_chart_rounded,
            title: 'Dashboard',
            subtitle: 'What each place earned this month',
            onTap: () => _open(const DashboardPage()),
          ),
      ],
    );
  }
}
