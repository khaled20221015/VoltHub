import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../profile/profile_page.dart';
import '../home/home_menu_page.dart';
import '../map/map_page.dart';
import '../wallet/wallet_page.dart';
import 'station_requests_page.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}


class _AdminHomePageState extends State<AdminHomePage> {
  int? _pending;

  @override
  void initState() {
    super.initState();
    _countPending();
  }

  Future<void> _countPending() async {
    try {
      final waiting = await ApiClient.instance.pendingChargers();

      if (mounted) setState(() => _pending = waiting.length);
    } on ApiException {
      if (mounted) setState(() => _pending = null);
    }
  }

  String get _queueSubtitle => switch (_pending) {
        null => 'Approve or turn down new stations',
        0 => 'Nothing waiting on you',
        1 => '1 station waiting on you',
        final n => '$n stations waiting on you',
      };

  Future<void> _openQueue() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const StationRequestsPage()),
    );

    if (mounted) _countPending();
  }

  @override
  Widget build(BuildContext context) {
    return HomeMenuPage(
      sectionLabel: 'Administration',
      items: [
        HomeMenuItem(
          icon: Icons.fact_check_outlined,
          title: 'Station requests',
          subtitle: _queueSubtitle,
          onTap: _openQueue,
        ),
        HomeMenuItem(
          icon: Icons.map_outlined,
          title: 'All stations',
          subtitle: 'Everything live on the map',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MapPage()),
          ),
        ),
        HomeMenuItem(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Platform wallet',
          subtitle: 'Booking fees collected from every booking',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const WalletPage(
                title: 'Platform wallet',
                caption: 'Booking fees collected',
                canTopUp: false,
              ),
            ),
          ),
        ),
        HomeMenuItem(
          icon: Icons.person_outline_rounded,
          title: 'My profile',
          subtitle: 'Your account and role',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfilePage()),
          ),
        ),
      ],
    );
  }
}
