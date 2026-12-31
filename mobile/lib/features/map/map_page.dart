import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api_client.dart';
import '../../core/charger.dart';
import '../../core/location_service.dart';
import '../../core/map_config.dart';
import '../../navigation/app_navigator.dart';
import '../../theme/app_colors.dart';
import '../../widgets/volt_mark.dart';
import '../auth/login_page.dart';
import '../station/station_details_page.dart';
import 'add_charger_page.dart';
import 'widgets/charger_pin.dart';
import 'widgets/charger_row.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> with RouteAware {
  final _api = ApiClient.instance;
  final _map = MapController();

  List<Charger> _chargers = const [];
  LatLng? _me;
  String? _locationNote;
  bool _locationBlocked = false;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _finedMe();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppNavigator.routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    AppNavigator.routeObserver.unsubscribe(this);
    super.dispose();
  }

  /// The map is on screen again. Someone may have signed in or out meanwhile,
  /// and the account and Add buttons depend on it.
  @override
  void didPopNext() => setState(() {});

  Future<void> _finedMe() async {
    setState(() {
      _loading = true;
      _error = null;

      _locationNote = null;
    });

    final location = await LocationService.instance.current();

    if (!mounted) return;

    setState(() {
      _me = location.hasPosition
          ? LatLng(location.latitude!, location.longitude!)
          : null;
      _locationNote = location.message;
      _locationBlocked = location.problem == LocationProblem.deniedForever;
    });

    try {
      final chargers = await _api.chargers(
        latitude: location.latitude,
        longitude: location.longitude,
      );

      if (!mounted) return;

      setState(() {
        _chargers = chargers;
        _loading = false;
      });

      if (_me != null) _map.move(_me!, 12); // Zoom level
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  bool get _isStationOwner => _api.session?.user.roles.contains('Station Owner') ?? false;

  Future<void> _account() async {
    // Opened from the home page: go back to it instead of opening a second one.
    if (_api.isSignedIn && _canGoBack) {
      AppNavigator.backToHome(context);
      return;
    }

    await Navigator.of(context).push(
      _api.isSignedIn
          ? AppNavigator.homePage(_api.session!.user.roles)
          : AppNavigator.authPage<void>(const LoginPage()),
    );

    if (mounted) _finedMe();
  }

  /// False for the map the app starts on, true for one opened from a home page.
  bool get _canGoBack => !(ModalRoute.of(context)?.isFirst ?? true);

  // The new place shows on the map once the admin approves it, so there is
  // nothing to reload here: the page goes on to My station status by itself.
  void _addCharger() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AddChargerPage()),
    );
  }

  Future<void> _openCharger(Charger charger) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StationDetailsPage(charger: charger),
      ),
    );

    if (mounted) setState(() {});
  }

  void _focusCharger(Charger charger) {
    _map.move(LatLng(charger.latitude, charger.longitude), 15);
    _openCharger(charger);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.brandTop,
        body: Column(
          children: [
            Expanded(flex: 5, child: _buildMap(context)),
            Expanded(flex: 6, child: _buildList(context)),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Map
  // ---------------------------------------------------------------------------

  Widget _buildMap(BuildContext context) {
    final c = context.colors;

    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _me ?? MapConfig.defaultCentre,
            initialZoom: MapConfig.defaultZoom,
            minZoom: 3,
            maxZoom: 18,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.volthub',
              maxZoom: 19,
            ),

            if (_me != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _me!,
                    width: 26,
                    height: 26,
                    child: const _MeDot(),
                  ),
                ],
              ),

            MarkerLayer(
              markers: [
                for (final charger in _chargers)
                  Marker(
                    point: LatLng(charger.latitude, charger.longitude),
                    width: 42,
                    height: 50,
                    alignment: Alignment.topCenter,
                    child: GestureDetector( // # // We use it to detect touch.
                      onTap: () => _openCharger(charger),
                      child: ChargerPin(type: charger.type),
                    ),
                  ),
              ],
            ),
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),

        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Row(
              children: [
                if (_canGoBack) ...[
                  _RoundButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 8),
                ],
                const _VoltHubBadge(),
                const Spacer(),
                _RoundButton(
                  icon: Icons.my_location_rounded,
                  onTap: _finedMe,
                  tooltip: 'Find me again',
                ),
                const SizedBox(width: 8),
                _RoundButton(
                  icon: _api.isSignedIn
                      ? Icons.account_circle_outlined
                      : Icons.login_rounded,
                  tooltip: _api.isSignedIn ? 'My account' : 'Sign in',
                  onTap: _account,
                ),
              ],
            ),
          ),
        ),

        if (_isStationOwner)
          Positioned(
            left: 14,
            bottom: 14,
            child: FloatingActionButton.extended(
              onPressed: _addCharger,
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              elevation: 2,
              icon: const Icon(Icons.add_location_alt_outlined, size: 20),
              label: const Text('Add'),
            ),
          ),

        if (_loading)
          Positioned.fill(
            child: ColoredBox(
              color: c.brandBottom.withValues(alpha: 0.45),
              child: Center(child: CircularProgressIndicator(color: c.primary)),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // The list under the map
  // ---------------------------------------------------------------------------

  Widget _buildList(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _me == null ? 'Chargers' : 'Nearest to you',
                    style: text.titleLarge,
                  ),
                ),
                if (!_loading)
                  Text('${_chargers.length}', style: text.bodySmall),
              ],
            ),
          ),

          if (_locationNote != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: _LocationNote(
                message: _locationNote!,
                actionLabel: _locationBlocked ? 'Settings' : 'Try again',
                onAction: _locationBlocked
                    ? LocationService.instance.openSettings
                    : _finedMe,
              ),
            ),

          Expanded(child: _buildRows(context)),
        ],
      ),
    );
  }

  Widget _buildRows(BuildContext context) {
    if (_loading) return const SizedBox.shrink();

    if (_error != null) {
      return _Empty(
        icon: Icons.cloud_off_rounded,
        title: 'Cannot reach VoltHub',
        detail: _error!,
        actionLabel: 'Try again',
        onAction: _finedMe,
      );
    }

    if (_chargers.isEmpty) {
      return const _Empty(
        icon: Icons.ev_station_outlined,
        title: 'No chargers yet',
        detail: 'A station owner has not added one on the map.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
      itemCount: _chargers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) => ChargerRow(
        charger: _chargers[i],
        onTap: () => _focusCharger(_chargers[i]),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Small pieces
// -----------------------------------------------------------------------------

class _MeDot extends StatelessWidget {
  const _MeDot();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF2F7BE8),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2F7BE8).withValues(alpha: 0.45),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }
}

class _VoltHubBadge extends StatelessWidget {
  const _VoltHubBadge();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
      decoration: BoxDecoration(
        color: c.brandBottom.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          VoltMark(size: 20, color: c.primary),
          const SizedBox(width: 8),
          const Text(
            'VoltHub',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.surface,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        color: c.ink,
        tooltip: tooltip,
      ),
    );
  }
}

class _LocationNote extends StatelessWidget {
  const _LocationNote({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(13, 10, 8, 10),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: c.outline),
      ),
      child: Row(
        children: [
          Icon(Icons.location_off_outlined, size: 18, color: c.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12.5, height: 1.4, color: c.inkSoft),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: c.primary,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.detail,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34, color: c.muted),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.45, color: c.muted),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(foregroundColor: c.primary),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
