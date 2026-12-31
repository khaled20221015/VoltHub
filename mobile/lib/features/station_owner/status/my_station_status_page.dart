import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/formats.dart';
import '../../../core/owner.dart';
import '../../../theme/app_colors.dart';
import '../../auth/widgets/status_banner.dart';
import 'widgets/place_status_card.dart';

class MyStationStatusPage extends StatefulWidget {
  const MyStationStatusPage({super.key, this.justAdded});

  /// The name of the place whose request was sent a moment ago, or null when
  /// the page was opened from the home page.
  final String? justAdded;

  @override
  State<MyStationStatusPage> createState() => _MyStationStatusPageState();
}

class _MyStationStatusPageState extends State<MyStationStatusPage> {
  OwnerStatus? _status;
  bool _loading = true;
  String? _error;
  Timer? _refresh;

  /// The "request sent" message, until it is closed.
  String? _done;

  @override
  void initState() {
    super.initState();

    final added = widget.justAdded;
    if (added != null) {
      _done = 'Your request to add $added was sent to the admin. '
          'It will appear on the map once approved.';
    }

    _load();
    _refresh = Timer.periodic(const Duration(minutes: 1), (_) => _load());
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final status = await ApiClient.instance.ownerStatus();

      if (!mounted) return;

      setState(() {
        _status = status;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final status = _status;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('My station status'),
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: c.outline)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: c.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 18, 20, 28 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            if (_done != null) ...[
              StatusBanner(
                message: _done!,
                tone: StatusTone.success,
                onDismiss: () => setState(() => _done = null),
              ),
              const SizedBox(height: 14),
            ],
            if (_error != null) ...[
              StatusBanner(
                message: _error!,
                onDismiss: () => setState(() => _error = null)
               ),
              const SizedBox(height: 14),
            ],

            if (status == null && _loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (status != null) ...[
              _SummaryTop(status: status),
              const SizedBox(height: 16),

              if (status.places.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text(
                    'You have not added a station or a home yet. Use "Add station" on the home screen.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
                  ),
                )
              else
                for (final place in status.places) ...[
                  PlaceStatusCard(place: place),
                  const SizedBox(height: 10),
                ],
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryTop extends StatelessWidget {
  const _SummaryTop({required this.status});

  final OwnerStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final count = status.places.length;

    Widget fact(Color dot, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
            const SizedBox(width: 7),
            Text(text, style: TextStyle(fontSize: 13.5, color: c.inkSoft)),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          count == 1 ? '1 place' : '$count places',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 18,
          runSpacing: 6,
          children: [
            fact(c.primary, status.baysInUse == 1 ? '1 bay in use now' : '${status.baysInUse} bays in use now'),
            fact(c.success, '${status.baysAvailable} available'),
            if (status.waitingForApproval > 0)
              fact(c.muted, '${status.waitingForApproval} waiting for approval'),
          ],
        ),
        const SizedBox(height: 6),
        Text('Updated ${dateTimeToClock(status.serverNow)}', style: TextStyle(fontSize: 12, color: c.muted)),
      ],
    );
  }
}
