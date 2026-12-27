import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../core/charger.dart';
import '../../auth/widgets/auth_text_field.dart';
import 'bay_draft.dart';
import 'speed_chip.dart';

// One plug being registered: its speed, its price per kWh and its power in
// kW. A home sends one of these; a station sends one per plug it has.
//
// Used by: AddChargerPage.
class BayCard extends StatelessWidget {
  const BayCard({
    super.key,
    required this.draft,
    required this.index,
    required this.enabled,
    required this.onRemove,
    required this.onSpeedChanged,
    required this.validatePrice,
    required this.validatePower,
  });

  final BayDraft draft;
  final int index;
  final bool enabled;
  final VoidCallback? onRemove;
  final ValueChanged<ChargingSpeed> onSpeedChanged;
  final String? Function(String?) validatePrice;
  final String? Function(String?) validatePower;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Bay ${index + 1}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: c.inkSoft,
                ),
              ),
              const Spacer(),
              if (onRemove != null)
                IconButton(
                  onPressed: enabled ? onRemove : null,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: c.muted,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Remove this bay',
                ),
            ],
          ),
          const SizedBox(height: 4),

          Row(
            children: [
              for (final speed in ChargingSpeed.values)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: speed == ChargingSpeed.slow ? 8 : 0,
                    ),
                    child: SpeedChip(
                      speed: speed,
                      selected: draft.speed == speed,
                      onTap: enabled ? () => onSpeedChanged(speed) : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AuthTextField(
                  label: 'Price / kWh',
                  hint: '0.85',
                  icon: Icons.payments_outlined,
                  controller: draft.priceController,
                  enabled: enabled,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: validatePrice,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AuthTextField(
                  label: 'Power kW',
                  hint: '22',
                  icon: Icons.bolt_outlined,
                  controller: draft.powerController,
                  enabled: enabled,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: validatePower,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
