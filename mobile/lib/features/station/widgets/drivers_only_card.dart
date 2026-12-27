import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// Shown on the station page to someone signed in who is not an EV Driver: an
// Admin or a Station Owner. Booking is how a bay gets switched on (a booking
// at Arduino Demo comes with the keypad code that lights its LED), and only
// drivers charge cars, so they see the station and its bays but cannot book.
// The API refuses their bookings as well, so this is not the only guard.
//
// Used by: StationDetailsPage.
class DriversOnlyCard extends StatelessWidget {
  const DriversOnlyCard({super.key, required this.role});

  /// What the person is signed in as: "Admin" or "Station Owner".
  final String role;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 22, color: c.inkSoft),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Booking is for EV Drivers',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Only an EV Driver account can book a bay and get its keypad code.'
            '${role.isEmpty ? '' : ' You are signed in as $role.'}',
            style: TextStyle(fontSize: 13, height: 1.45, color: c.inkSoft),
          ),
        ],
      ),
    );
  }
}
