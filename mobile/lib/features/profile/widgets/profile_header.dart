import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../theme/app_colors.dart';

// The top of My profile, on the brand gradient:
//
//   ←  My profile
//
//   (KZ)  Khaled Zahi
//         @khaled
//         [ EV Driver ]
//
// The back arrow only shows when there is a page to go back to.
//
// Used by: ProfilePage.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.user});

  final SessionUser user;

  /// "Khaled Zahi" gives "KZ", "sara" gives "S".
  static String initialsOf(SessionUser user) {
    final words = user.fullName.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();

    if (words.isEmpty) {
      return user.userName.isEmpty ? '?' : user.userName[0].toUpperCase();
    }

    final first = words.first[0];
    final last = words.length > 1 ? words.last[0] : '';

    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canGoBack = Navigator.of(context).canPop();

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.brandTop, c.brandBottom],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 48,
                child: Row(
                  children: [
                    if (canGoBack)
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        color: Colors.white,
                        tooltip: 'Back',
                      )
                    else
                      const SizedBox(width: 12),
                    const Text(
                      'My profile',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: c.primary,
                      foregroundColor: c.onPrimary,
                      child: Text(
                        initialsOf(user),
                        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName.isEmpty ? user.userName : user.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${user.userName}',
                            style: TextStyle(fontSize: 13.5, color: Colors.white.withValues(alpha: 0.65)),
                          ),
                          if (user.roles.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                user.roles.join(' · '),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
