// My profile, the same page for every role: the person's details and a sign
// out button, and never the access or refresh token. An EV Driver also sees
// what station owners rated them.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/api_client.dart';
import 'package:volthub/features/profile/profile_page.dart';
import 'package:volthub/features/profile/widgets/profile_header.dart';
import 'package:volthub/theme/app_theme.dart';

Session sessionFor(String role, {String? phone}) => Session(
      accessToken: 'eyJ.secret-access-token',
      refreshToken: 'secret-refresh-token',
      user: SessionUser(
        id: 2,
        userName: 'khaled',
        email: 'khaled@volthub.local',
        fullName: 'Khaled Zahi',
        roles: [role],
        phoneNumber: phone,
        createdAt: DateTime(2026, 9, 3, 21, 59),
      ),
    );

Future<void> pumpProfile(WidgetTester tester, Session session) async {
  ApiClient.instance.session = session;
  addTearDown(() => ApiClient.instance.session = null);

  await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const ProfilePage()));
}

void main() {
  for (final role in ['EV Driver', 'Station Owner', 'Admin']) {
    testWidgets('$role: shows who they are', (tester) async {
      await pumpProfile(tester, sessionFor(role, phone: '0791234567'));

      expect(find.text('My profile'), findsOneWidget);
      expect(find.text('KZ'), findsOneWidget);
      expect(find.text('@khaled'), findsOneWidget);

      for (final value in ['Khaled Zahi', 'khaled', 'khaled@volthub.local', '0791234567', '3 Sep 2026']) {
        expect(find.text(value), findsWidgets, reason: value);
      }
      expect(find.text(role), findsNWidgets(2), reason: 'the chip at the top and the Role row');

      // The driver's ratings sit above it, so it may be further down the page.
      await tester.scrollUntilVisible(find.text('Sign out'), 200);
      expect(find.text('Sign out'), findsOneWidget);
    });

    testWidgets('$role: ratings from station owners only for an EV Driver', (tester) async {
      await pumpProfile(tester, sessionFor(role));

      expect(
        find.text('YOUR RATING FROM STATION OWNERS'),
        role == 'EV Driver' ? findsOneWidget : findsNothing,
      );
    });

    testWidgets('$role: never shows a token or anything for Swagger', (tester) async {
      await pumpProfile(tester, sessionFor(role));

      for (final text in ['token', 'Token', 'secret', 'Swagger', 'Permissions', 'LED']) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
    });
  }

  testWidgets('a phone number left out at sign up says so', (tester) async {
    await pumpProfile(tester, sessionFor('EV Driver'));

    expect(find.text('Not added'), findsOneWidget);
  });

  test('initials come from the full name, or the user name when there is none', () {
    SessionUser user(String fullName, String userName) => SessionUser(
          id: 1,
          userName: userName,
          email: '',
          fullName: fullName,
          roles: const [],
        );

    expect(ProfileHeader.initialsOf(user('Khaled Zahi', 'khaled')), 'KZ');
    expect(ProfileHeader.initialsOf(user('  Sara  ', 'sara')), 'S');
    expect(ProfileHeader.initialsOf(user('Omar Al Haddad', 'demo.omar')), 'OH');
    expect(ProfileHeader.initialsOf(user('', 'admin')), 'A');
  });
}
