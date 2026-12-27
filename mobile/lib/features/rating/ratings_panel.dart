import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/rating.dart';
import '../../theme/app_colors.dart';
import '../../widgets/section_title.dart';
import 'widgets/rating_tile.dart';
import 'widgets/star_row.dart';

// A block that loads ratings and shows them:
//
//   RATINGS
//   ┌──────────────────────────────────────────────┐
//   │ 4.1  ★★★★☆                                    │
//   │ ───────────────────────────────────────────  │
//   │ Salma                              ★★★☆☆     │
//   │ “Charging was slower than I expected.”        │
//   │ …                                             │
//   │             See more ratings                  │
//   └──────────────────────────────────────────────┘
//
// It does not know whose ratings they are: the page passes [load].
//   StationDetailsPage  → ApiClient.stationRatings(id)   what drivers said about the station
//   ProfilePage         → ApiClient.myDriverRatings()    what owners said about the driver
//
// Used by: StationDetailsPage, ProfilePage.
class RatingsPanel extends StatefulWidget {
  const RatingsPanel({
    super.key,
    required this.title,
    required this.load,
    required this.emptyText,
    this.showStation = false,
    this.preview = 3,
  });

  final String title;
  final Future<RatingSummary> Function() load;
  final String emptyText;

  /// True on the driver's profile: each row names the station, not the writer.
  final bool showStation;

  /// How many ratings show before "See more ratings".
  final int preview;

  @override
  State<RatingsPanel> createState() => _RatingsPanelState();
}

class _RatingsPanelState extends State<RatingsPanel> {
  RatingSummary? _summary;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final summary = await widget.load();

      if (mounted) {
        setState(() {
          _summary = summary;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  void _showAll(RatingSummary summary) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AllRatingsSheet(
        title: widget.title,
        summary: summary,
        showStation: widget.showStation,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final summary = _summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(widget.title),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.outline),
          ),
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))),
                )
              : _error != null
                  ? Row(
                      children: [
                        Expanded(
                          child: Text('Could not load ratings.', style: TextStyle(fontSize: 13, color: c.muted)),
                        ),
                        TextButton(onPressed: _fetch, child: const Text('Try again')),
                      ],
                    )
                  : summary == null || summary.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              StarRow(stars: 0, size: 18),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(widget.emptyText, style: TextStyle(fontSize: 13, color: c.muted)),
                              ),
                            ],
                          ),
                        )
                      : _filled(summary),
        ),
      ],
    );
  }

  Widget _filled(RatingSummary summary) {
    final c = context.colors;
    final shown = summary.latest.take(widget.preview).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              starsLabel(summary.average ?? 0),
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: c.ink),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StarRow(stars: summary.average ?? 0, size: 18),
                const SizedBox(height: 2),
                Text('out of 5 · ${ratingsCountLabel(summary.count)}', style: TextStyle(fontSize: 12, color: c.muted)),
              ],
            ),
          ],
        ),
        if (shown.isNotEmpty) ...[
          const SizedBox(height: 8),
          Divider(height: 1, color: c.outline),
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.outline),
            RatingTile(rating: shown[i], showStation: widget.showStation),
          ],
        ],
        if (summary.latest.length > shown.length)
          TextButton(
            onPressed: () => _showAll(summary),
            child: const Text('See more ratings'),
          )
        else
          const SizedBox(height: 6),
      ],
    );
  }
}

/// Every rating the API sent (the newest 20), in a sheet.
class _AllRatingsSheet extends StatelessWidget {
  const _AllRatingsSheet({required this.title, required this.summary, required this.showStation});

  final String title;
  final RatingSummary summary;
  final bool showStation;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      builder: (context, scroll) => Container(
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(22, 12, 22, 20 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: c.outlineStrong, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${starsLabel(summary.average ?? 0)} out of 5 from ${ratingsCountLabel(summary.count)}. '
              'Newest first.',
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < summary.latest.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.outline),
              RatingTile(rating: summary.latest[i], showStation: showStation),
            ],
          ],
        ),
      ),
    );
  }
}
