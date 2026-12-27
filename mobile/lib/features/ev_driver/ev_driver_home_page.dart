import 'package:flutter/material.dart';

import '../profile/profile_page.dart';
import '../booking/my_bookings_page.dart';
import '../home/home_menu_page.dart';
import '../map/map_page.dart';
import '../wallet/wallet_page.dart';
import 'spending/spending_page.dart';

class EvDriverHomePage extends StatelessWidget {
  const EvDriverHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return HomeMenuPage(
      sectionLabel: 'My charging',
      items: [
        HomeMenuItem(
          icon: Icons.person_outline_rounded,
          title: 'My profile',
          subtitle: 'Your account and role',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfilePage()),
          ),
        ),
        HomeMenuItem(
          icon: Icons.travel_explore_outlined,
          title: 'Search for station',
          subtitle: 'Find a charger near you',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MapPage()),
          ),
        ),
        HomeMenuItem(
          icon: Icons.history_rounded,
          title: 'My bookings',
          subtitle: 'Upcoming, past and cancelled',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MyBookingsPage()),
          ),
        ),
        HomeMenuItem(
          icon: Icons.bar_chart_rounded,
          title: 'My spending',
          subtitle: 'Today, this week and this month',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SpendingPage()),
          ),
        ),
        HomeMenuItem(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Check my balance',
          subtitle: 'What is left in your wallet',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const WalletPage()),
          ),
        ),
      ],
    );
  }
}
