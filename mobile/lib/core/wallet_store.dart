import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'wallet.dart';

class WalletStore extends ChangeNotifier {
  WalletStore._();

  static final WalletStore instance = WalletStore._();
  static const String currency = 'JOD';
  static const double maxTopUp = 1000;
  static const double maxBalance = 5000;

  final ValueNotifier<int?> balanceQirsh = ValueNotifier(null);

  List<WalletTransaction> _history = const [];

  List<WalletTransaction> get history => List.unmodifiable(_history);

  bool get isLoaded => balanceQirsh.value != null;

  double get balance => (balanceQirsh.value ?? 0) / 100;


  Future<String?> refresh() async {
    try {
      load(await ApiClient.instance.wallet());
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }


  Future<String?> topUp({required double amount, required String cardLast4}) async {
    final refused = check(amount, currentBalance: balance);

    if (refused != null) return refused;

    try {
      load(await ApiClient.instance.topUp(amount: amount, cardLast4: cardLast4));
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }


  static String? check(double amount, {required double currentBalance}) {
    if (amount.isNaN || amount.isInfinite) {
      return 'That is not an amount.';
    }

    if (amount <= 0) {
      return 'Enter an amount above zero.';
    }

    if (amount > maxTopUp) {
      return 'The most you can add at once is ${maxTopUp.toStringAsFixed(0)} $currency.';
    }

    // Round to qirsh once, here, so the comparison below is exact.
    final qirsh = (amount * 100).round();

    if (qirsh <= 0) {
      return 'That rounds down to nothing. Try at least 0.01 $currency.';
    }

    final next = (currentBalance * 100).round() + qirsh;

    if (next < 0) {
      return 'A balance cannot go below zero.';
    }

    if (next > maxBalance * 100) {
      return 'A wallet can hold ${maxBalance.toStringAsFixed(0)} $currency at most.';
    }

    return null;
  }

  void load(Wallet wallet) {
    _history = List.unmodifiable(wallet.transactions);
    balanceQirsh.value = wallet.balanceQirsh;
    notifyListeners();
  }

  void setBalance(double newBalance) {
    balanceQirsh.value = (newBalance * 100).round();
    notifyListeners();
  }


  void clear() {
    _history = const [];
    balanceQirsh.value = null;
    notifyListeners();
  }
}
