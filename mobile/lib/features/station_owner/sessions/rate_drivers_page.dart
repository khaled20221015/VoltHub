import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/rating.dart';
import '../../../theme/app_colors.dart';
import '../../auth/widgets/status_banner.dart';
import '../../rating/rating_sheet.dart';
import 'widgets/owner_session_card.dart';

// =============================================================================
// RateDriversPage — the Station Owner rates the drivers who charged with them.
// =============================================================================
//
// Opened from "Rate drivers" on the Station Owner's home page. It lists the
// charging sessions at the owner's places that are OVER and REALLY CHARGED,
// newest first (the API sends the last 50). A booking that is still running,
// was cancelled before it charged, or never charged at all is not here, so it
// cannot be rated.
//
//   RateDriversPage          this file: loads the sessions, filters, rates
//   ├─ OwnerSessionCard      widgets/owner_session_card.dart   one session
//   └─ RatingSheet           ../../rating/rating_sheet.dart    stars + comment
//
// Where the data comes from:
//
//   ApiClient.ownerSessions   GET  /api/owner/sessions
//   ApiClient.rateDriver      POST /api/owner/sessions/{bookingId}/rating
class RateDriversPage extends StatefulWidget {
  const RateDriversPage({super.key});

  @override
  State<RateDriversPage> createState() => _RateDriversPageState();
}

class _RateDriversPageState extends State<RateDriversPage> {
  final _api = ApiClient.instance;

  List<OwnerSession> _sessions = const [];
  bool _loading = true;

  /// True: only the sessions still waiting for a rating.
  bool _onlyToRate = true;

  /// Rated while this page is open. They stay under "To rate" until the next
  /// load, so the owner sees the stars they just gave instead of the card vanishing.
  final _ratedNow = <int>{};

  String? _error;
  String? _done;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final sessions = await _api.ownerSessions();

      if (!mounted) return;

      setState(() {
        _ratedNow.clear();
        _sessions = sessions;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _rate(OwnerSession session) async {
    final rating = await RatingSheet.show(
      context,
      title: 'Rate ${session.driverName}',
      subtitle: '${session.chargerName} · ${session.bayLabel}\n'
          'How did this driver treat your station?',
      hint: 'Anything to add? (optional) e.g. left the cable on the floor, overstayed, left the bay clean…',
      send: (stars, comment) => _api.rateDriver(bookingId: session.bookingId, stars: stars, comment: comment),
    );

    if (rating == null || !mounted) return;

    setState(() {
      _ratedNow.add(session.bookingId);

      // Swap the card in place, so the list does not jump.
      _sessions = [
        for (final s in _sessions) s.bookingId == session.bookingId ? s.rated(rating) : s,
      ];
      _done = 'Thanks! Your rating of ${session.driverName} was saved.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final toRate = _sessions.where((s) => s.canRate).length;
    final shown = _onlyToRate
        ? _sessions.where((s) => s.canRate || _ratedNow.contains(s.bookingId)).toList()
        : _sessions;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('Rate drivers'),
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
          padding: EdgeInsets.fromLTRB(20, 16, 20, 28 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Text(
              'Charging sessions at your places that are over. Rate how each driver treated your station.',
              style: TextStyle(fontSize: 13, height: 1.45, color: c.muted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text('To rate ($toRate)'),
                  selected: _onlyToRate,
                  onSelected: (_) => setState(() => _onlyToRate = true),
                ),
                ChoiceChip(
                  label: Text('All (${_sessions.length})'),
                  selected: !_onlyToRate,
                  onSelected: (_) => setState(() => _onlyToRate = false),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (_error != null) ...[
              StatusBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
              const SizedBox(height: 14),
            ],
            if (_done != null) ...[
              StatusBanner(
                message: _done!,
                tone: StatusTone.success,
                onDismiss: () => setState(() => _done = null),
              ),
              const SizedBox(height: 14),
            ],

            if (_loading && _sessions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 50),
                child: Center(
                  child: Text(
                    _onlyToRate ? 'Nothing left to rate.' : 'No finished charging sessions yet.',
                    style: TextStyle(color: c.muted),
                  ),
                ),
              )
            else
              for (final session in shown) ...[
                OwnerSessionCard(
                  session: session,
                  onRate: session.canRate ? () => _rate(session) : null,
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}
