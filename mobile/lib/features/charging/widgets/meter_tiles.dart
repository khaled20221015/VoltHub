import 'package:flutter/material.dart';

import '../../../core/charging.dart';
import '../../../core/formats.dart';
import '../../../theme/app_colors.dart';


//   ┌─────────────┬─────────────┐
//   │ ENERGY      │ SPENT       │
//   │ 1.284 kWh   │ 0.32 JOD    │
//   └─────────────┴─────────────┘

//   Energy (kWh) = Power (kW) × charged hours
//   Spent        = Energy (kWh) × price per kWh



class MeterTiles extends StatelessWidget {
  const MeterTiles({super.key, required this.session});

  final ChargingSession session;

  @override
  Widget build(BuildContext context) {
    final live = session.isCharging;

    return Row(
      children: [
        Expanded(
          child: _MeterTile(
            label: 'ENERGY',
            value: session.energyLabel,
            icon: Icons.electric_bolt_rounded,
            live: live,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MeterTile(
            label: 'SPENT',
            value: money(session.spent, session.currency),
            icon: Icons.payments_outlined,
            live: live,
          ),
        ),
      ],
    );
  }
}

class _MeterTile extends StatelessWidget {
  const _MeterTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.live,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: live ? c.primary.withValues(alpha: 0.45) : c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: live ? c.primary : c.muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: live ? c.primary : c.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
