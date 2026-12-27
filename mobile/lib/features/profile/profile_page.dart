import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../theme/app_colors.dart';
import '../rating/ratings_panel.dart';
import 'widgets/profile_details.dart';
import 'widgets/profile_header.dart';

// =============================================================================
// ProfilePage — "My profile", the same page for every role.
// =============================================================================
//
// Who opens it: the EV Driver, the Station Owner and the Admin, from
// "My profile" on their home page. Someone signed in with none of those roles
// lands here straight after signing in.
//
// It shows the person and nothing else:
//
//   ProfilePage            this file: reads the session, signs out
//   ├─ ProfileHeader       widgets/profile_header.dart    name, @user name, role
//   ├─ ProfileDetails      widgets/profile_details.dart   name, email, phone, role, member since
//   └─ RatingsPanel        ../rating/ratings_panel.dart   EV Driver only: what station owners rated you
//
// The access token and refresh token are never shown. The app keeps them to
// talk to the API, and they are no business of the person holding the phone.
// Swagger has its own sign in (POST /api/auth/login) for anyone testing the API.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _signOut(BuildContext context) async {
    final navigator = Navigator.of(context);

    await ApiClient.instance.logout();

    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final user = ApiClient.instance.session?.user;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not signed in.')));
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.background,
        body: Column(
          children: [
            ProfileHeader(user: user),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, 22, 20, 28 + MediaQuery.viewPaddingOf(context).bottom),
                children: [
                  Text('Account', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  ProfileDetails(user: user),
                  const SizedBox(height: 24),
                  if (user.isEvDriver) ...[
                    RatingsPanel(
                      title: 'Your rating from station owners',
                      load: ApiClient.instance.myDriverRatings,
                      emptyText: 'No ratings yet. Station owners can rate you after you charge with them.',
                      showStation: true,
                    ),
                    const SizedBox(height: 24),
                  ],
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => _signOut(context),
                      icon: const Icon(Icons.logout_rounded, size: 19),
                      label: const Text('Sign out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.danger,
                        side: BorderSide(color: c.danger.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
