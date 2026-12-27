import 'package:flutter/material.dart';

import '../../../core/formats.dart';
import '../../../core/wallet.dart';
import '../../../theme/app_colors.dart';

// One transaction in the wallet history: an icon, what it was, when, and how
// much came in (+, green) or went out (−).
//
// Used by: WalletPage, for every role. The same row shows a driver's top up,
// a booking paid, a refund, the Admin's booking fee, the Station Owner's
// charging revenue and the weekly transfer that moves those earnings out to
// their bank. The words come from the API (entry.label and
// entry.description in core/wallet.dart); this file only draws them.
class HistoryRow extends StatelessWidget {
  const HistoryRow({super.key, required this.entry});

  final WalletTransaction entry;

  /// "3:14 pm" for today, "12 Sep, 3:14 pm" for anything older.
  String get _when {
    final at = entry.at;
    final time = dateTimeToClock12(at);

    final now = DateTime.now();
    final isToday = at.year == now.year && at.month == now.month && at.day == now.day;

    if (isToday) return time;

    return '${at.day} ${monthName(at.month)}, $time';
  }

  /// A gift for the welcome credit, a loop for a refund, a bank for the weekly
  /// transfer of an owner's earnings, and an arrow for everything else: down for
  /// money in, up for money out.
  IconData get _icon {
    if (entry.isWelcome) return Icons.card_giftcard_rounded;
    if (entry.isRefund) return Icons.replay_rounded;
    if (entry.isWithdrawal) return Icons.account_balance_rounded;
    return entry.isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = entry.isCredit ? c.success : c.ink;
    final sign = entry.isCredit ? '+' : '−';

    return Container(
      padding: const EdgeInsets.fromLTRB(13, 11, 14, 11),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tone.withValues(alpha: 0.12),
            ),
            child: Icon(_icon, size: 18, color: tone),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.walletLabel,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 2),
                // What it was for, then when. A refund row, for example, says
                // how many minutes were used and that the fee was kept.
                Text(
                  entry.description.isEmpty ? _when : '${entry.description} · $_when',
                  style: TextStyle(fontSize: 12, height: 1.35, color: c.muted),
                ),
              ],
            ),
          ),
          Text(
            '$sign ${entry.amount.abs().toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: tone,
            ),
          ),
        ],
      ),
    );
  }
}
