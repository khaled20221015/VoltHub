import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// A drawing of a bank card that fills in as the driver types.
//
// Used by: TopUpForm, above the card fields. It only draws; it holds no state
// and sends nothing anywhere.
class CardPreview extends StatelessWidget {
  const CardPreview({
    super.key,
    required this.number,
    required this.name,
    required this.expiry,
  });

  /// Exactly what is in the fields right now, even half typed.
  final String number;
  final String name;
  final String expiry;

  /// What has been typed, with dots for the rest, in groups of four:
  /// "4242  42••  ••••  ••••". The card always looks like a card.
  String get _masked {
    final filled = number.replaceAll(' ', '').padRight(16, '•');

    return [
      filled.substring(0, 4),
      filled.substring(4, 8),
      filled.substring(8, 12),
      filled.substring(12, 16),
    ].join('  ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final holder = name.trim().isEmpty ? 'YOUR NAME' : name.trim().toUpperCase();

    return Container(
      height: 188,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.brandTop, c.brandBottom],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top: the chip and the brand.
          Row(
            children: [
              Container(
                width: 38,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      c.primary.withValues(alpha: 0.95),
                      c.primary.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'VoltHub',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          const Spacer(),

          // Middle: the number.
          Text(
            _masked,
            style: const TextStyle(
              fontSize: 19,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const Spacer(),

          // Bottom: who and until when.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: _CardField(label: 'CARD HOLDER', value: holder)),
              const SizedBox(width: 16),
              _CardField(
                label: 'EXPIRES',
                value: expiry.isEmpty ? 'MM/YY' : expiry,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A small caption over a value, like "EXPIRES" over "08/29".
class _CardField extends StatelessWidget {
  const _CardField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 8.5,
            letterSpacing: 1,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.45),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
