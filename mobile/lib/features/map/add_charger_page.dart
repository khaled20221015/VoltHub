import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api_client.dart';
import '../../core/charger.dart';
import '../../core/formats.dart';
import '../../core/location_service.dart';
import '../../core/map_config.dart';
import '../../navigation/app_navigator.dart';
import '../../theme/app_colors.dart';
import '../../widgets/step_transition.dart';
import '../auth/widgets/auth_text_field.dart';
import '../auth/widgets/primary_button.dart';
import '../auth/widgets/status_banner.dart';
import 'widgets/quarter_hour_picker.dart';
import 'widgets/time_tile.dart';
import 'widgets/kind_card.dart';
import 'widgets/bay_card.dart';
import 'widgets/bay_draft.dart';

// A Station Owner adding a place to the map, in three steps:
//   1. is it a home or a station?
//   2. drag the map until the pin sits on it
//   3. name it, then price each bay
class AddChargerPage extends StatefulWidget {
  const AddChargerPage({super.key});

  @override
  State<AddChargerPage> createState() => _AddChargerPageState();
}

enum _Step { kind, place, details }

class _AddChargerPageState extends State<AddChargerPage> {
  final _map = MapController();
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _address = TextEditingController();

  final List<BayDraft> _bays = [];

  _Step _step = _Step.kind;
  ChargerType? _type;
  LatLng _pin = MapConfig.defaultCentre;
  bool _busy = false;
  String? _error;

  bool _openAllDay = true;
  int _opensAt = 6 * 60;     //  360 minute => 6:00 AM
  int _closesAt = 23 * 60;   //  1380 minute => 11:00 PM

  Future<void> _pickTime({required bool opens}) async {
    final minutes = await QuarterHourPicker.show(
      context,
      title: opens ? 'Opens at' : 'Closes at',
      initialMinutes: opens ? _opensAt : _closesAt,
      isClosingTime: !opens,
    );

    if (minutes == null || !mounted) return;

    setState(() {
      if (opens) {
        _opensAt = minutes;
      } else {
        _closesAt = minutes;
      }
    });
  }

  bool get _isHome => _type == ChargerType.home;

  @override
  void initState() {
    super.initState();
    _centreOnMe();
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    for (final bay in _bays) {
      bay.dispose();
    }
    super.dispose();
  }

  Future<void> _centreOnMe() async {
    final location = await LocationService.instance.current();

    if (!mounted || !location.hasPosition) return;

    final me = LatLng(location.latitude!, location.longitude!);

    setState(() => _pin = me);

    if (_step == _Step.place) _map.move(me, 15);
  }

  void _seedBays(ChargerType type) {
    for (final bay in _bays) {
      bay.dispose();
    }
    _bays.clear();

    if (_isHome) {
      _bays.add(BayDraft(speed: ChargingSpeed.slow, power: '7.4'));
    } else {
      _bays
        ..add(BayDraft(speed: ChargingSpeed.slow, power: '22'))
        ..add(BayDraft(speed: ChargingSpeed.fast, power: '60'));
    }
  }

  String? _validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Give this place a name.';
    if (v.length < 3) return 'That is too short.';
    return null;
  }

  String? _validatePrice(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Needs a price.';

    final parsed = double.tryParse(v);
    if (parsed == null) return 'Numbers only, like 0.85';
    if (parsed <= 0) return 'Must be more than zero.';
    if (parsed > 1000) return 'That is too high.';
    return null;
  }

  String? _validatePower(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Needs kW.';

    final parsed = double.tryParse(v);
    if (parsed == null) return 'Numbers only, like 11';
    if (parsed <= 0 || parsed > 400) return 'Between 1 and 400.';
    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!_formKey.currentState!.validate()) return;

    if (!_openAllDay && _closesAt <= _opensAt) {
      setState(() => _error = 'Closing time has to come after opening time.');
      return;
    }

    setState(() => _busy = true);

    final error = await ApiClient.instance.addCharger(
      name: _name.text.trim(),
      address: _address.text.trim(),
      type: _type!,
      latitude: _pin.latitude,
      longitude: _pin.longitude,
      opensAt: _openAllDay ? null : minutesToClock24(_opensAt),
      closesAt: _openAllDay ? null : minutesToClock24(_closesAt),
      bays: [
        for (final bay in _bays)
          NewBay(
            speed: bay.speed,
            pricePerKWh: double.parse(bay.priceController.text.trim()),
            powerKw: double.parse(bay.powerController.text.trim()),
          ),
      ],
    );

    if (!mounted) return;

    setState(() {
      _busy = false;
      _error = error;
    });

    if (error == null) {
      AppNavigator.afterAddingStation(context, _name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final page = Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(switch (_step) {
          _Step.kind => 'What are you adding?',
          _Step.place => 'Where is it?',
          _Step.details => 'Its details',
        }),
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: c.outline)),
        leading: IconButton(
          onPressed: _back,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: StepTransition(
        step: _step.index,
        child: switch (_step) {
          _Step.kind => _buildKind(context),
          _Step.place => _buildPlace(context),
          _Step.details => _buildDetails(context),
        },
      ),
    );

    // The phone's own back button does what the arrow does: one step back,
    // and it leaves the page only from the first step.
    return PopScope(
      canPop: _step == _Step.kind,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: page,
    );
  }

  void _back() {
    // The request is on its way to the API: stay until it answers.
    if (_busy) return;

    switch (_step) {
      case _Step.kind:
        Navigator.of(context).pop();
      case _Step.place:
        setState(() => _step = _Step.kind);
      case _Step.details:
        setState(() => _step = _Step.place);
    }
  }

  // ---------------------------------------------------------------------------
  // 1. home or station
  // ---------------------------------------------------------------------------

  Widget _buildKind(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        Text('Is this a home or a station?', style: text.titleLarge),
        const SizedBox(height: 6),
        Text(
          'It decides which pin drivers see on the map, and how many charging '
          'bays you can price.',
          style: text.bodyMedium,
        ),
        const SizedBox(height: 22),

        KindCard(
          icon: Icons.ev_station_rounded,
          title: 'Charging station',
          subtitle:
              'A public place anyone can drive to. Several bays, each priced on its own.',
          selected: _type == ChargerType.station,
          onTap: () => setState(() {
            _type = ChargerType.station;
            _seedBays(ChargerType.station);
          }),
        ),
        const SizedBox(height: 12),
        KindCard(
          icon: Icons.home_rounded,
          title: 'Home charger',
          subtitle: 'A charger at your home you share. One bay only.',
          selected: _type == ChargerType.home,
          onTap: () => setState(() {
            _type = ChargerType.home;
            _seedBays(ChargerType.home);
          }),
        ),
        const SizedBox(height: 26),

        PrimaryButton(
          label: 'Next',
          busyLabel: '',
          busy: false,
          onPressed: () {
            if (_type == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Pick one to carry on.')),
              );
              return;
            }
            setState(() => _step = _Step.place);
          },
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 2. put the pin on it
  // ---------------------------------------------------------------------------

  Widget _buildPlace(BuildContext context) {
    final c = context.colors;

    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: _pin,
                  initialZoom: 15,
                  minZoom: 3,
                  maxZoom: 18,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                
                  onPositionChanged: (position, _) =>
                      setState(() => _pin = position.center),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.volthub',
                    maxZoom: 19,
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),

              IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 42),
                  child: Icon(
                    Icons.location_on,
                    size: 46,
                    color: c.primary,
                    shadows: const [
                      Shadow(color: Colors.black38, blurRadius: 8),
                    ],
                  ),
                ),
              ),

              Positioned(
                right: 14,
                bottom: 84,
                child: Material(
                  color: c.surface,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: IconButton(
                    onPressed: _centreOnMe,
                    icon: const Icon(Icons.my_location_rounded, size: 20),
                    color: c.ink,
                    tooltip: 'Move to me',
                  ),
                ),
              ),
            ],
          ),
        ),

        Container(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            16 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(top: BorderSide(color: c.outline)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Drag the map until the pin is on your '
                '${_isHome ? "home" : "station"}.',
                style: TextStyle(fontSize: 13.5, color: c.inkSoft),
              ),
              const SizedBox(height: 6),
              Text(
                '${_pin.latitude.toStringAsFixed(5)}, '
                '${_pin.longitude.toStringAsFixed(5)}',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  color: c.muted,
                ),
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: 'Use this spot',
                busyLabel: '',
                busy: false,
                onPressed: () => setState(() => _step = _Step.details),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 3. name it, then price every bay
  // ---------------------------------------------------------------------------

  Widget _buildDetails(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        children: [
          Row(
            children: [
              Icon(
                _isHome ? Icons.home_rounded : Icons.ev_station_rounded,
                size: 20,
                color: c.primary,
              ),
              const SizedBox(width: 9),
              Text(
                _isHome ? 'Home charger' : 'Charging station',
                style: text.titleMedium,
              ),
              const Spacer(),
              Text(
                '${_pin.latitude.toStringAsFixed(4)}, '
                '${_pin.longitude.toStringAsFixed(4)}',
                style: TextStyle(fontSize: 11.5, color: c.muted),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (_error != null) ...[
            StatusBanner(
              message: _error!,
              onDismiss: () => setState(() => _error = null),
            ),
            const SizedBox(height: 16),
          ],

          AuthTextField(
            label: 'Name',
            hint: _isHome ? 'Dabouq Home Charger' : 'Abdali Boulevard Charging Hub',
            icon: Icons.badge_outlined,
            controller: _name,
            enabled: !_busy,
            validator: _validateName,
          ),
          const SizedBox(height: 14),

          AuthTextField(
            label: 'Address (optional)',
            hint: 'Abdali Boulevard, Amman',
            icon: Icons.place_outlined,
            controller: _address,
            enabled: !_busy,
            validator: (_) => null,
          ),
          const SizedBox(height: 22),

          Text(
            'OPENING HOURS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: c.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Drivers can only book inside these hours, every day. Times go in quarter hours: 06:00, 06:15, 06:30, 06:45.',
            style: TextStyle(fontSize: 12.5, height: 1.45, color: c.muted),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: c.outline),
            ),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  value: _openAllDay,
                  onChanged: _busy ? null : (on) => setState(() => _openAllDay = on),
                  title: Text(
                    'Open all day',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink),
                  ),
                  subtitle: Text(
                    _openAllDay ? 'Bookable around the clock' : '${minutesToClock24(_opensAt)} – ${minutesToClock24(_closesAt)}',
                    style: TextStyle(fontSize: 12.5, color: c.muted),
                  ),
                  activeThumbColor: c.primary,
                  contentPadding: const EdgeInsets.fromLTRB(16, 2, 10, 2),
                ),
                if (!_openAllDay) ...[
                  Divider(color: c.outline, height: 1),
                  Row(
                    children: [
                      Expanded(
                        child: TimeTile(
                          label: 'Opens',
                          value: minutesToClock24(_opensAt),
                          onTap: _busy ? null : () => _pickTime(opens: true),
                        ),
                      ),
                      Container(width: 1, height: 44, color: c.outline),
                      Expanded(
                        child: TimeTile(
                          label: 'Closes',
                          value: minutesToClock24(_closesAt),
                          onTap: _busy ? null : () => _pickTime(opens: false),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),

          Row(
            children: [
              Text(
                _isHome ? 'YOUR CHARGER' : 'CHARGING BAYS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: c.muted,
                ),
              ),
              const Spacer(),
              if (!_isHome)
                Text(
                  _bays.length == 1 ? '1 bay' : '${_bays.length} bays',
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _isHome
                ? 'A home has one charger. Say how fast it is and what it costs.'
                : 'Price each bay on its own — fast charging usually costs more '
                    'than slow.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45, 
              color: c.muted
              ),
          ),
          const SizedBox(height: 12),

          for (var i = 0; i < _bays.length; i++) ...[
            BayCard(
              draft: _bays[i],
              index: i,
              enabled: !_busy,
              onRemove: _isHome || _bays.length == 1
                  ? null
                  : () => setState(() => _bays.removeAt(i).dispose()),
              onSpeedChanged: (speed) => setState(() => _bays[i].speed = speed),
              validatePrice: _validatePrice,
              validatePower: _validatePower,
            ),
            const SizedBox(height: 10),
          ],

          if (!_isHome) ...[
            const SizedBox(height: 2),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => setState(() => _bays.add(
                        BayDraft(speed: ChargingSpeed.fast, power: '60'),
                      )),
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('Add another bay'),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.primary,
                side: BorderSide(color: c.outlineStrong),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),

          PrimaryButton(
            label: 'Put it on the map',
            busyLabel: 'Saving…',
            busy: _busy,
            onPressed: _save,
            icon: Icons.check_rounded,
          ),
        ],
      ),
    );
  }
}
