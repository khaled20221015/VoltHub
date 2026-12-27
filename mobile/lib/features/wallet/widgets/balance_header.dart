import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/wallet_store.dart';
import '../../../theme/app_colors.dart';

// The top of the wallet page: a back button, the page title, and the balance
// in large type on the brand colour.
//
// Used by: WalletPage, for every role.
class BalanceHeader extends StatelessWidget {
  const BalanceHeader({
    super.key,
    required this.title,
    required this.caption,
    required this.balanceQirsh,
  });

  final String title;
  final String caption;

  /// The balance in qirsh (hundredths of a dinar), straight from WalletStore.
  /// Null means the API has not answered yet.
  final ValueListenable<int?> balanceQirsh;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.brandTop, c.brandBottom],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: Colors.white,
                    tooltip: 'Back',
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      caption,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Only this part listens to the balance, so a change
                    // repaints the number and nothing else on the screen.
                    ValueListenableBuilder<int?>(
                      valueListenable: balanceQirsh,
                      builder: (context, qirsh, _) => _Amount(qirsh: qirsh),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "44.20 JOD", or a faded "—.—— JOD" while the API has not answered.
class _Amount extends StatelessWidget {
  const _Amount({required this.qirsh});

  final int? qirsh;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final loaded = qirsh != null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        // Showing 0.00 before the answer arrives would look like an empty wallet.
        Text(
          loaded ? (qirsh! / 100).toStringAsFixed(2) : '—.——',
          style: TextStyle(
            fontSize: 40,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: -1,
            color: loaded ? Colors.white : Colors.white.withValues(alpha: 0.45),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          WalletStore.currency,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: c.primary,
          ),
        ),
      ],
    );
  }
}
