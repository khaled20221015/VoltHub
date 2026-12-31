import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/wallet_store.dart';
import '../../theme/app_colors.dart';
import '../auth/widgets/status_banner.dart';
import 'widgets/balance_header.dart';
import 'widgets/history_row.dart';
import 'widgets/top_up_form.dart';

// =============================================================================
// WalletPage — the signed in user's wallet, for every role.
// =============================================================================
//
// The page does not know or care who is signed in. The API picks the wallet
// from the token, so each person only ever sees their own:
//
//   Who             Opened from                     Title             Top up form
//   EV Driver       "Check my balance" (home)       My balance        shown
//   EV Driver       "Top up" on the booking summary My balance        shown
//   Station Owner   "Earnings" (home)               Earnings          hidden
//   Admin           "Platform wallet" (home)        Platform wallet   hidden
//
// Drivers put money in with a card. Station Owners and the Admin only
// receive money (charging revenue and booking fees), so they get the balance
// and the history with no form.
//
// How the pieces fit:
//
//   WalletPage            this file: loads the wallet, lays the pieces out
//   ├─ BalanceHeader      widgets/balance_header.dart   the big number
//   ├─ TopUpForm          widgets/top_up_form.dart      card form, drivers only
//   │  ├─ CardPreview     widgets/card_preview.dart     the drawn card
//   │  └─ QuickAmountChip widgets/quick_amount_chip.dart  3 / 5 / 10
//   └─ HistoryRow         widgets/history_row.dart      one line per transaction
//
// Where the data comes from:
//
//   WalletStore (core/wallet_store.dart)  ->  ApiClient  ->  GET /api/wallet
//
// The store holds the last answer from the API and tells this page when it
// changes, so a top up redraws the balance and the history without this page
// doing anything.
class WalletPage extends StatefulWidget {
  const WalletPage({
    super.key,
    this.title = 'My balance',
    this.caption = 'Available to spend',
    this.canTopUp = true,
    this.returnAfterTopUp = false,
  });

  /// The line at the top: "My balance", "Earnings", "Platform wallet".
  final String title;

  /// The small line above the number: what the balance means for this person.
  final String caption;

  /// True for drivers, who add money with a card. False for the Station
  /// Owner and the Admin, who only receive.
  final bool canTopUp;

  /// True when the booking summary sent the driver here for more money: once it
  /// is added the page closes, and the summary is there with the new balance.
  final bool returnAfterTopUp;

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  final _wallet = WalletStore.instance;

  /// Why the wallet could not be loaded, or null when it loaded fine.
  String? _loadError;

  @override
  void initState() {
    super.initState();

    // The history is read straight off the store, so the page redraws
    // whenever the store learns something new, including after a top up.
    _wallet.addListener(_refresh);

    _load();
  }

  @override
  void dispose() {
    _wallet.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  /// Asks the API for the wallet. Runs when the page opens and on pull down.
  Future<void> _load() async {
    final failed = await _wallet.refresh();

    if (!mounted) return;

    setState(() => _loadError = failed);
  }

  // ---------------------------------------------------------------------------
  // Layout: the balance on the brand colour, then a sheet with the rest.
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.brandBottom,
        body: Column(
          children: [
            BalanceHeader(
              title: widget.title,
              caption: widget.caption,
              balanceQirsh: _wallet.balanceQirsh,
            ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: c.background,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(26)),
                ),
                clipBehavior: Clip.antiAlias,
                child: _buildSheet(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSheet(BuildContext context) {
    final c = context.colors;
    final history = _wallet.history;

    return RefreshIndicator(
      onRefresh: _load,
      color: c.primary,
      child: ListView(
        // Pull to refresh has to work even when the list is too short to scroll.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          22,
          20,
          28 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          // 1. The wallet could not be loaded.
          if (_loadError != null) ...[
            StatusBanner(
              message: _loadError!,
              onDismiss: () => setState(() => _loadError = null),
            ),
            const SizedBox(height: 16),
          ],

          // 2. Drivers: the card form.
          if (widget.canTopUp) ...[
            TopUpForm(
              onToppedUp: widget.returnAfterTopUp ? () => Navigator.of(context).pop() : null,
            ),
            const SizedBox(height: 30),
          ],

          // 3. Owner and Admin with nothing in yet: say so instead of a blank.
          if (!widget.canTopUp && _wallet.isLoaded && history.isEmpty)
            const _NothingYet(),

          // 4. Everyone: every transaction, newest first.
          if (history.isNotEmpty) ...[
            Text(
              'HISTORY',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                color: c.muted,
              ),
            ),
            const SizedBox(height: 10),
            for (final entry in history) ...[
              HistoryRow(entry: entry),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

/// What the Station Owner or the Admin sees before any money has come in.
class _NothingYet extends StatelessWidget {
  const _NothingYet();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 40, color: c.muted),
          const SizedBox(height: 10),
          Text('Nothing has come in yet.', style: TextStyle(color: c.muted)),
        ],
      ),
    );
  }
}
