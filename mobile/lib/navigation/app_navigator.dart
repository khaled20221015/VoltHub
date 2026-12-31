import 'package:flutter/material.dart';

import '../core/booking.dart';
import '../features/admin/admin_home_page.dart';
import '../features/booking/my_bookings_page.dart';
import '../features/ev_driver/ev_driver_home_page.dart';
import '../features/profile/profile_page.dart';
import '../features/station_owner/station_owner_home_page.dart';
import '../features/station_owner/status/my_station_status_page.dart';

// Where the app goes after something is finished, all in one place.
//
//   Finished                      Goes to              Back then goes to
//   Booking confirmed             My bookings          home (or the map)
//   Station request sent          My station status    home (or the map)
//   Signed in / account created   the role's home      the map
//   ... in the middle of booking  that same station    the map
//
// "Back" never returns to a form that was already sent: the pages of the
// finished job are taken off the stack when the next one opens.
//
// Used by: MapPage, LoginPage, SignUpPage, StationDetailsPage, AddChargerPage.
class AppNavigator {
  const AppNavigator._();

  /// The name of a role's home page on the stack.
  static const homeRoute = 'home';

  /// The name of the sign in, sign up and forgot password pages.
  static const authRoute = 'auth';

  /// Tells MapPage when it is on screen again. Given to MaterialApp in main.dart.
  static final routeObserver = RouteObserver<ModalRoute<void>>();

  /// Each role has its own home page. An account with none of the three roles
  /// gets My profile, which works for anyone signed in.
  static Widget homeFor(List<String> roles) => roles.contains('Admin')
      ? const AdminHomePage()
      : roles.contains('Station Owner')
          ? const StationOwnerHomePage()
          : roles.contains('EV Driver')
              ? const EvDriverHomePage()
              : const ProfilePage();

  static Route<void> homePage(List<String> roles) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: homeRoute),
        builder: (_) => homeFor(roles),
      );

  static Route<T> authPage<T>(Widget page) => MaterialPageRoute<T>(
        settings: const RouteSettings(name: authRoute),
        builder: (_) => page,
      );

  /// The home page when it is on the stack, or the map, which is always first.
  static bool _isHomeOrMap(Route<dynamic> route) =>
      route.settings.name == homeRoute || route.isFirst;

  /// Goes back to the home page that is already open, instead of opening another.
  static void backToHome(BuildContext context) =>
      Navigator.of(context).popUntil(_isHomeOrMap);

  /// Signed in. [returnToPage] is true when sign in was asked for in the
  /// middle of something: every auth page closes and that page is there again.
  static void afterSignIn(
    BuildContext context, {
    required List<String> roles,
    required bool returnToPage,
  }) {
    final navigator = Navigator.of(context);

    if (returnToPage) {
      navigator.popUntil((route) => route.settings.name != authRoute);
    } else {
      navigator.pushAndRemoveUntil(homePage(roles), (route) => route.isFirst);
    }
  }

  /// Booked: My bookings opens with [booking] at the top.
  static void afterBooking(BuildContext context, Booking booking) =>
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => MyBookingsPage(justBooked: booking)),
        _isHomeOrMap,
      );

  /// Request sent: My station status opens, where the new place is waiting.
  static void afterAddingStation(BuildContext context, String name) =>
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => MyStationStatusPage(justAdded: name)),
        _isHomeOrMap,
      );
}
