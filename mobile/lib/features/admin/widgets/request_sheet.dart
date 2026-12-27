import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../core/charger.dart';
import '../../../core/formats.dart';

// The whole submission, as the sheet that opens from a row in the queue:
// where it is, when it opens, every bay with its speed and price, and the
// two buttons that decide it. The admin says yes or no, and nothing else:
// there is no reason to write.
//
// Used by: StationRequestsPage.
class RequestSheet extends StatelessWidget {
  const RequestSheet({super.key, required this.request, required this.onDecide});

  final Charger request;
  final void Function(bool approve) onDecide;

  String get _submitted {
    final at = request.submittedAt;
    if (at == null) return '—';

    final local = at.toLocal();

    return '${local.day}/${local.month}/${local.year}  ${dateTimeToClock12(local)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        22 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: c.outlineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: c.primary.withValues(alpha: 0.14),
                ),
                child: Icon(
                  request.isHome ? Icons.home_rounded : Icons.ev_station_rounded,
                  size: 26,
                  color: c.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      request.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleLarge,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      request.isHome ? 'Home charger' : 'Charging station',
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Section(
                    title: 'WHO AND WHEN',
                    rows: [
                      ('Owner', request.ownerName.isEmpty ? '—' : request.ownerName),
                      ('Submitted', _submitted),
                    ],
                  ),
                  const SizedBox(height: 14),

                  _Section(
                    title: 'WHERE',
                    rows: [
                      ('Address', request.address?.isNotEmpty == true
                          ? request.address!
                          : 'Not given'),
                      (
                        'Coordinates',
                        '${request.latitude.toStringAsFixed(5)}, '
                            '${request.longitude.toStringAsFixed(5)}'
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Text(
                    'CHARGING BAYS · ${request.bayCountLabel}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: c.muted,
                    ),
                  ),
                  const SizedBox(height: 9),

                  for (final bay in request.bays) ...[
                    _BayLine(bay: bay),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () => onDecide(false),
                    icon: const Icon(Icons.close_rounded, size: 19),
                    label: const Text('Turn down'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.danger,
                      side: BorderSide(color: c.danger.withValues(alpha: 0.5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () => onDecide(true),
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: const Text('Approve'),
                    style: FilledButton.styleFrom(
                      backgroundColor: c.success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            color: c.muted,
          ),
        ),
        const SizedBox(height: 9),
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: c.outline),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                  decoration: BoxDecoration(
                    border: i == rows.length - 1
                        ? null
                        : Border(bottom: BorderSide(color: c.outline)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 92,
                        child: Text(
                          rows[i].$1,
                          style: TextStyle(fontSize: 13, color: c.muted),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          rows[i].$2,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BayLine extends StatelessWidget {
  const _BayLine({required this.bay});

  final ChargingBay bay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = bay.isFast ? c.primary : c.inkSoft;

    return Container(
      padding: const EdgeInsets.fromLTRB(13, 11, 14, 11),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: bay.isFast ? c.primary.withValues(alpha: 0.4) : c.outline,
        ),
      ),
      child: Row(
        children: [
          Icon(
            bay.isFast ? Icons.bolt_rounded : Icons.access_time_rounded,
            size: 19,
            color: accent,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              '${bay.speedLabel} · ${bay.powerLabel}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: c.ink,
              ),
            ),
          ),
          Text(
            bay.priceLabel,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
