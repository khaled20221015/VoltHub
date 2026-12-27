import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// Shown on the station page to someone who has not signed in. Which bays are
// free, and booking one, both need an account, so this says so and opens
// the sign in page.
//
// Used by: StationDetailsPage.
class SignInCard extends StatelessWidget {
  const SignInCard({super.key, required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: c.primaryWash,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.event_available_outlined, size: 22, color: c.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sign in to book a bay',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'See which bays are free right now, from when to when each one is '
            'free, and book the time that suits you.',
            style: TextStyle(fontSize: 13, height: 1.45, color: c.inkSoft),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: onSignIn,
              icon: const Icon(Icons.login_rounded, size: 19),
              label: const Text('Sign in'),
              style: FilledButton.styleFrom(
                backgroundColor: c.primary,
                foregroundColor: c.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
