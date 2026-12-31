import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/wallet_store.dart';
import '../../../theme/app_colors.dart';
import '../../auth/widgets/auth_text_field.dart';
import '../../auth/widgets/primary_button.dart';
import '../../auth/widgets/status_banner.dart';
import 'card_input_formatters.dart';
import 'card_preview.dart';
import 'quick_amount_chip.dart';

// The card form that adds money to the wallet.
//
// Used by: WalletPage, for EV Drivers only (canTopUp: true).
//
// The card is a demo: no number is charged or stored. Only the last four
// digits are sent, to label the row in the history.
//
// What happens when "Add to wallet" is pressed:
//   1. validate every field           (the _validate... methods below)
//   2. WalletStore.topUp(...)          checks the amount again, then calls
//   3. POST /api/wallet/top-up         which saves it in SQL Server
//   4. the store keeps the new wallet  and WalletPage redraws the balance
//      and the history by itself
class TopUpForm extends StatefulWidget {
  const TopUpForm({super.key, this.onToppedUp});

  /// Runs after the money was added. Null keeps the form on screen with a
  /// message, which is what the wallet opened from the home page does.
  final VoidCallback? onToppedUp;

  @override
  State<TopUpForm> createState() => _TopUpFormState();
}

class _TopUpFormState extends State<TopUpForm> {
  final _wallet = WalletStore.instance;
  final _formKey = GlobalKey<FormState>();

  final _cardNumber = TextEditingController();
  final _cardName = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  final _amount = TextEditingController();

  /// The amounts offered as one tap buttons under the amount field, in JOD.
  static const _quickAmounts = [3, 5, 10];

  bool _busy = false;

  /// The result of the last press: why it failed, or what was added.
  String? _error;
  String? _done;

  @override
  void initState() {
    super.initState();

    // The drawn card mirrors what is being typed, so it has to redraw on every
    // keystroke rather than only when the form is sent.
    for (final controller in [_cardNumber, _cardName, _expiry]) {
      controller.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final controller in [_cardNumber, _cardName, _expiry]) {
      controller.removeListener(_refresh);
    }
    for (final controller in [_cardNumber, _cardName, _expiry, _cvv, _amount]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------------------------
  // Checks, one per field. Each returns the message to show, or null if fine.
  // ---------------------------------------------------------------------------

  String? _validateCard(String? value) {
    final digits = (value ?? '').replaceAll(' ', '');

    if (digits.isEmpty) return 'Enter the number on the card.';
    if (digits.length < 16) return 'A card number is 16 digits.';
    return null;
  }

  String? _validateName(String? value) {
    final v = value?.trim() ?? '';

    if (v.isEmpty) return 'Enter the name printed on the card.';
    if (v.length < 3) return 'That is too short.';
    return null;
  }

  String? _validateExpiry(String? value) {
    final v = value?.trim() ?? '';

    if (v.isEmpty) return 'Enter the expiry date.';
    if (v.length < 5) return 'Use MM/YY, like 08/29.';

    final month = int.tryParse(v.substring(0, 2));
    final year = int.tryParse(v.substring(3));

    if (month == null || year == null) return 'Use MM/YY, like 08/29.';
    if (month < 1 || month > 12) return 'There is no month ${v.substring(0, 2)}.';

    // A card is valid until the end of its expiry month.
    final expires = DateTime(2000 + year, month + 1);

    if (expires.isBefore(DateTime.now())) return 'That card has expired.';
    return null;
  }

  String? _validateCvv(String? value) {
    final v = value?.trim() ?? '';

    if (v.isEmpty) return 'Enter the 3 digits on the back.';
    if (v.length < 3) return 'The CVV is 3 digits.';
    return null;
  }

  String? _validateAmount(String? value) {
    final v = value?.trim() ?? '';

    if (v.isEmpty) return 'How much do you want to add?';

    final parsed = double.tryParse(v);

    if (parsed == null) return 'Numbers only, like 5 or 2.50';
    if (parsed <= 0) return 'The amount has to be above zero.';

    if (parsed > WalletStore.maxTopUp) {
      return 'The most you can add at once is '
          '${WalletStore.maxTopUp.toStringAsFixed(0)} ${WalletStore.currency}.';
    }

    return null;
  }

  // ---------------------------------------------------------------------------
  // Sending it
  // ---------------------------------------------------------------------------

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _error = null;
      _done = null;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);

    final amount = double.parse(_amount.text.trim());
    final digits = _cardNumber.text.replaceAll(' ', '');
    final last4 = digits.substring(digits.length - 4);

    // The number on screen only changes once SQL Server has saved it.
    final refused = await _wallet.topUp(amount: amount, cardLast4: last4);

    if (!mounted) return;

    setState(() {
      _busy = false;
      _error = refused;

      if (refused == null) {
        _done = '${amount.toStringAsFixed(2)} ${WalletStore.currency} added to your wallet.';
        _amount.clear();
        _cvv.clear();
      }
    });

    if (refused == null) widget.onToppedUp?.call();
  }

  void _pickQuickAmount(int amount) {
    setState(() {
      _amount.text = '$amount';
      _amount.selection = TextSelection.collapsed(offset: _amount.text.length);
    });
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Top up', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Add money with a card. Nothing here is charged — this is a demo.',
            style: TextStyle(fontSize: 13, height: 1.5, color: c.muted),
          ),
          const SizedBox(height: 18),

          CardPreview(
            number: _cardNumber.text,
            name: _cardName.text,
            expiry: _expiry.text,
          ),
          const SizedBox(height: 20),

          if (_error != null) ...[
            StatusBanner(
              message: _error!,
              onDismiss: () => setState(() => _error = null),
            ),
            const SizedBox(height: 16),
          ],

          if (_done != null) ...[
            StatusBanner(
              message: _done!,
              tone: StatusTone.success,
              onDismiss: () => setState(() => _done = null),
            ),
            const SizedBox(height: 16),
          ],

          // --- The card ---

          AuthTextField(
            label: 'Card number',
            hint: '4242 4242 4242 4242',
            icon: Icons.credit_card_outlined,
            controller: _cardNumber,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            inputFormatters: [CardNumberFormatter()],
            validator: _validateCard,
          ),
          const SizedBox(height: 14),

          AuthTextField(
            label: 'Name on card',
            hint: 'KHALED ALSAMMAN',
            icon: Icons.person_outline_rounded,
            controller: _cardName,
            enabled: !_busy,
            keyboardType: TextInputType.name,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z .'-]")),
              LengthLimitingTextInputFormatter(26),
            ],
            validator: _validateName,
          ),
          const SizedBox(height: 14),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AuthTextField(
                  label: 'Expiry',
                  hint: 'MM/YY',
                  icon: Icons.calendar_today_outlined,
                  controller: _expiry,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ExpiryFormatter()],
                  validator: _validateExpiry,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AuthTextField(
                  label: 'CVV',
                  hint: '123',
                  icon: Icons.lock_outline_rounded,
                  controller: _cvv,
                  enabled: !_busy,
                  obscure: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  validator: _validateCvv,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Divider(color: c.outline, height: 1),
          const SizedBox(height: 20),

          // --- How much ---

          AuthTextField(
            label: 'Amount in ${WalletStore.currency}',
            hint: '5',
            icon: Icons.payments_outlined,
            controller: _amount,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            inputFormatters: [MoneyFormatter()],
            validator: _validateAmount,
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              for (final amount in _quickAmounts) ...[
                Expanded(
                  child: QuickAmountChip(
                    amount: amount,
                    selected: _amount.text.trim() == '$amount',
                    onTap: _busy ? null : () => _pickQuickAmount(amount),
                  ),
                ),
                if (amount != _quickAmounts.last) const SizedBox(width: 10),
              ],
            ],
          ),
          const SizedBox(height: 24),

          PrimaryButton(
            label: 'Add to wallet',
            busyLabel: 'Adding…',
            busy: _busy,
            onPressed: _submit,
            icon: Icons.add_rounded,
          ),
        ],
      ),
    );
  }
}
