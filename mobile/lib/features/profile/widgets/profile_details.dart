import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/formats.dart';
import '../../../theme/app_colors.dart';

// The person's details, one row each, and nothing technical: no tokens, no
// permissions.
//
//   Full name      Khaled Zahi
//   User name      khaled
//   Email          khaled@volthub.local
//   Phone          0791234567        (or "Not added")
//   Role           EV Driver
//   Member since   3 Sep 2026
//
// Everything comes from the signed in session: the API sends it with the
// login answer (CurrentUserDto), so the page needs no call of its own.
//
// Used by: ProfilePage.
class ProfileDetails extends StatelessWidget {
  const ProfileDetails({super.key, required this.user});

  final SessionUser user;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = user.phoneNumber?.trim() ?? '';
    final since = user.createdAt;

    final rows = <(IconData, String, String)>[
      (Icons.badge_outlined, 'Full name', user.fullName.isEmpty ? '—' : user.fullName),
      (Icons.alternate_email_rounded, 'User name', user.userName),
      (Icons.mail_outline_rounded, 'Email', user.email.isEmpty ? '—' : user.email),
      (Icons.phone_outlined, 'Phone', phone.isEmpty ? 'Not added' : phone),
      (Icons.verified_user_outlined, 'Role', user.roles.isEmpty ? '—' : user.roles.join(', ')),
      if (since != null) (Icons.event_outlined, 'Member since', dateOf(since)),
    ];

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: c.outline)),
              ),
              child: Row(
                children: [
                  Icon(rows[i].$1, size: 19, color: c.muted),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 104,
                    child: Text(rows[i].$2, style: TextStyle(fontSize: 13.5, color: c.muted)),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].$3,
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.ink),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
