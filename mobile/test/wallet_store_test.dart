// The wallet with no network in sight: the checks that stop a bad amount from
// leaving the phone, and parsing what GET /api/wallet sends back.
//
// The balance itself lives in the API, so "adding money" is not tested here;
// the API's own rules cover that. What is tested is everything the phone
// decides on its own. Every amount is in Jordanian dinars.

import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/wallet.dart';
import 'package:volthub/core/wallet_store.dart';

/// Shaped exactly like the JSON the API returns for a new driver who topped
/// up once, booked once and cancelled: welcome credit, card top up, booking
/// paid, refund.
Map<String, dynamic> walletJson() => {
      'balance': 11.44,
      'currency': 'JOD',
      'transactions': [
        {
          'id': 4,
          'amount': 6.29,
          'method': 'Refund',
          'status': 'Completed',
          'cardLast4': null,
          'bookingId': 12,
          'description': 'Booking #12 at Al Olaya Hub cancelled before it started: charging refunded, fee kept',
          'createdAtUtc': '2026-09-13T10:25:00',
        },
        {
          'id': 3,
          'amount': -9.85,
          'method': 'Wallet',
          'status': 'Completed',
          'cardLast4': null,
          'bookingId': 12,
          'description': 'Booking #12 at Al Olaya Hub, 60 min incl. 0.50 fee',
          'createdAtUtc': '2026-09-13T10:20:00',
        },
        {
          'id': 2,
          'amount': 5.0,
          'method': 'Card',
          'status': 'Completed',
          'cardLast4': '4242',
          'bookingId': null,
          'description': 'Top up from card •••• 4242',
          'createdAtUtc': '2026-09-13T10:15:00',
        },
        {
          'id': 1,
          'amount': 10.0,
          'method': 'Welcome',
          'status': 'Completed',
          'cardLast4': null,
          'bookingId': null,
          'description': 'Welcome credit for a new driver',
          'createdAtUtc': '2026-09-13T10:00:00',
        },
      ],
    };

void main() {
  group('what the phone refuses before asking the API', () {
    String? check(double amount, [double balance = 7.55]) =>
        WalletStore.check(amount, currentBalance: balance);

    test('a sensible amount goes through', () {
      expect(check(5), isNull);
      expect(check(0.01), isNull);
      expect(check(WalletStore.maxTopUp), isNull);
    });

    test('a negative amount', () {
      expect(check(-5), isNotNull);
    });

    test('zero', () {
      expect(check(0), isNotNull);
    });

    test('an amount that rounds down to nothing', () {
      expect(check(0.004), isNotNull);
    });

    test('more than the one-go limit', () {
      expect(check(WalletStore.maxTopUp + 1), isNotNull);
    });

    test('anything that would take the wallet over what it can hold', () {
      expect(check(1, WalletStore.maxBalance), isNotNull);
      expect(check(1, WalletStore.maxBalance - 1), isNull);
    });

    test('anything that is not a number', () {
      expect(check(double.nan), isNotNull);
      expect(check(double.infinity), isNotNull);
    });

    test('names the currency in its messages', () {
      expect(check(WalletStore.maxTopUp + 1), contains('JOD'));
    });
  });

  group('what the API sends back', () {
    final rows = Wallet.fromJson(walletJson()).transactions;

    test('parses the balance and the rows under it, newest first', () {
      final wallet = Wallet.fromJson(walletJson());

      expect(wallet.balance, 11.44);
      expect(wallet.balanceQirsh, 1144);
      expect(wallet.currency, 'JOD');
      expect(wallet.transactions.length, 4);
      expect(wallet.transactions.first.id, 4);
    });

    test('labels a card top up with the last four digits', () {
      final row = rows[2];

      expect(row.isCredit, isTrue);
      expect(row.isWelcome, isFalse);
      expect(row.cardLast4, '4242');
      expect(row.walletLabel, 'Top up · card •••• 4242');
      expect(row.description, 'Top up from card •••• 4242');
    });

    test('labels the welcome credit as such', () {
      final row = rows.last;

      expect(row.isWelcome, isTrue);
      expect(row.walletLabel, 'Welcome credit');
      expect(row.amount, 10.0);
    });

    test('a booking paid out of the wallet is money out, named by its number', () {
      final row = rows[1];

      expect(row.isCredit, isFalse);
      expect(row.isBooking, isTrue);
      expect(row.isRefund, isFalse);
      expect(row.walletLabel, 'Booking #12 paid');
      expect(row.description, contains('Al Olaya Hub'));
    });

    test('a refund is money in, named by the booking it came from', () {
      final row = rows.first;

      expect(row.isCredit, isTrue);
      expect(row.isRefund, isTrue);
      expect(row.isBooking, isFalse);
      expect(row.walletLabel, 'Refund · booking #12');
      expect(row.description, contains('fee kept'));
    });

    test('a booking fee in the admin wallet is money in, never a booking paid', () {
      final row = WalletTransaction.fromJson({
        'id': 17,
        'amount': 0.5,
        'method': 'Commission',
        'bookingId': 6,
        'description': 'Booking fee from booking #6 at Khaled zahi',
        'createdAtUtc': '2026-09-13T18:10:00',
      });

      expect(row.isCredit, isTrue);
      expect(row.isCommission, isTrue);
      expect(row.isBooking, isFalse);
      expect(row.walletLabel, 'Booking fee · booking #6');
    });

    test('charging revenue in an owner wallet is money in, never a booking paid', () {
      final row = WalletTransaction.fromJson({
        'id': 18,
        'amount': 17.6,
        'method': 'Payout',
        'bookingId': 7,
        'description': 'Charging revenue from booking #7 at Salem zaid: 2 of 5 min used before it was cancelled',
        'createdAtUtc': '2026-09-13T18:11:00',
      });

      expect(row.isCredit, isTrue);
      expect(row.isPayout, isTrue);
      expect(row.isBooking, isFalse);
      expect(row.walletLabel, 'Charging revenue · booking #7');
    });

    test('the weekly transfer out to the bank is money out, not a session', () {
      final row = WalletTransaction.fromJson({
        'id': 19,
        'amount': -865.40,
        'method': 'Withdrawal',
        'bookingId': null,
        'description': 'Weekly transfer of your earnings to your bank account',
        'createdAtUtc': '2026-10-31T02:00:00',
      });

      expect(row.isCredit, isFalse);
      expect(row.isWithdrawal, isTrue);
      expect(row.isBooking, isFalse);
      expect(row.isPayout, isFalse);
      expect(row.walletLabel, 'Transferred to your bank');
    });

    test('reads the UTC time as UTC even without the Z', () {
      expect(rows[2].at.toUtc(), DateTime.utc(2026, 9, 13, 10, 15));
    });

    test('survives missing fields', () {
      final wallet = Wallet.fromJson(const {});

      expect(wallet.balance, 0);
      expect(wallet.currency, 'JOD');
      expect(wallet.transactions, isEmpty);
    });
  });

  group('the store', () {
    final store = WalletStore.instance;

    setUp(store.clear);

    test('starts unloaded, so the page can tell "0.00" from "not yet"', () {
      expect(store.isLoaded, isFalse);
      expect(store.balanceQirsh.value, isNull);
      expect(store.history, isEmpty);
    });

    test('holds what the API sent', () {
      store.load(Wallet.fromJson(walletJson()));

      expect(store.isLoaded, isTrue);
      expect(store.balance, 11.44);
      expect(store.history.length, 4);
    });

    test('takes the balance a booking or a refund left behind', () {
      store.load(Wallet.fromJson(walletJson()));
      store.setBalance(0.15);

      expect(store.balance, 0.15);
    });

    test('forgets everything on sign out', () {
      store.load(Wallet.fromJson(walletJson()));
      store.clear();

      expect(store.isLoaded, isFalse);
      expect(store.history, isEmpty);
    });

    test('keeps the balance exact in qirsh', () {
      store.load(Wallet.fromJson({'balance': 0.3, 'transactions': []}));

      expect(store.balanceQirsh.value, 30);
    });
  });
}
