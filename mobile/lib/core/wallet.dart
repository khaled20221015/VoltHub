class Wallet {
  const Wallet({
    required this.balance,
    required this.currency,
    required this.transactions,
  });

  final double balance;
  final String currency;

  final List<WalletTransaction> transactions;

  int get balanceQirsh => (balance * 100).round();

  factory Wallet.fromJson(Map<String, dynamic> json) => Wallet(
        balance: (json['balance'] as num?)?.toDouble() ?? 0,
        currency: json['currency'] as String? ?? 'JOD',
        transactions: (json['transactions'] as List? ?? const [])
            .map((e) => WalletTransaction.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.amount,
    required this.method,
    required this.status,
    required this.cardLast4,
    required this.bookingId,
    required this.description,
    required this.at,
  });

  final int id;

  final double amount;

  /// Card, Welcome, Wallet, Refund, Commission, Payout or Withdrawal.
  final String method;

  /// Completed, Pending, Failed or Refunded.
  final String status;

  final String? cardLast4;

  final int? bookingId;

  final String description;

  final DateTime at;

  bool get isCredit => amount >= 0;

  bool get isWelcome => method.toLowerCase() == 'welcome';

  bool get isRefund => method.toLowerCase() == 'refund';
  // to the Admin.  
  bool get isCommission => method.toLowerCase() == 'commission';
  // to the Station Owner.
  bool get isPayout => method.toLowerCase() == 'payout';
  // The Station Owner's earnings leaving VoltHub for their own bank, once a week.
  bool get isWithdrawal => method.toLowerCase() == 'withdrawal';

  bool get isBooking => bookingId != null && !isRefund && !isCommission && !isPayout;

  String get walletLabel {
    if (isWelcome) return 'Welcome credit';
    if (isCommission) return bookingId == null ? 'Booking fee' : 'Booking fee · booking #$bookingId';
    if (isPayout) return bookingId == null ? 'Charging revenue' : 'Charging revenue · booking #$bookingId';
    if (isRefund) return bookingId == null ? 'Refund' : 'Refund · booking #$bookingId';
    if (isWithdrawal) return 'Transferred to your bank';
    if (isBooking) return 'Booking #$bookingId paid';
    if (cardLast4 != null && cardLast4!.isNotEmpty) return 'Top up · card •••• $cardLast4';
    if (method.toLowerCase() == 'card') return 'Card top up';
    return isCredit ? 'Money in' : 'Charging session';
  }

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    final raw = json['createdAtUtc'] as String? ?? '';
    final parsed = DateTime.tryParse(raw.endsWith('Z') || raw.contains('+') ? raw : '${raw}Z');
    return WalletTransaction(
      id: json['id'] as int? ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      method: json['method'] as String? ?? '',
      status: json['status'] as String? ?? '',
      cardLast4: json['cardLast4'] as String?,
      bookingId: json['bookingId'] as int?,
      description: json['description'] as String? ?? '',
      at: (parsed ?? DateTime.now().toUtc()).toLocal(),
    );
  }
}
