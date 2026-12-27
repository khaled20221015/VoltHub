// The wallet screen is shared by all three roles. These tests draw it the way
// each role opens it and check that the right pieces show up: the card form
// for a driver, and only the balance and history for the owner and the Admin.
//
// No real API is reached. Flutter's test environment refuses every network
// call, so the page's own load fails quietly and what is on screen is what
// the tests put into WalletStore beforehand.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/wallet.dart';
import 'package:volthub/core/wallet_store.dart';
import 'package:volthub/features/wallet/wallet_page.dart';
import 'package:volthub/features/wallet/widgets/quick_amount_chip.dart';
import 'package:volthub/theme/app_theme.dart';

import 'wallet_store_test.dart' show walletJson;

Future<void> pumpWallet(WidgetTester tester, WalletPage page) async {
  // Tall enough that the history sits on screen under the card form.
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: page));
  await tester.pumpAndSettle();
}

void main() {
  final store = WalletStore.instance;

  setUp(() => store.load(Wallet.fromJson(walletJson())));
  tearDown(store.clear);

  testWidgets('a driver gets the balance, the card form and the history',
      (tester) async {
    await pumpWallet(tester, const WalletPage());

    expect(find.text('My balance'), findsOneWidget);
    expect(find.text('11.44'), findsOneWidget);

    expect(find.text('Top up'), findsOneWidget);
    expect(find.text('Card number'), findsOneWidget);
    expect(find.text('Add to wallet'), findsOneWidget);
    // The amount field's hint is also "5", so look for the buttons by type.
    expect(
      tester.widgetList<QuickAmountChip>(find.byType(QuickAmountChip)).map((chip) => chip.amount),
      [3, 5, 10],
    );

    expect(find.text('HISTORY'), findsOneWidget);
    expect(find.text('Refund · booking #12'), findsOneWidget);
  });

  testWidgets('the Station Owner sees earnings with no card form',
      (tester) async {
    await pumpWallet(
      tester,
      const WalletPage(
        title: 'Earnings',
        caption: 'Charging revenue from your stations',
        canTopUp: false,
      ),
    );

    expect(find.text('Earnings'), findsOneWidget);
    expect(find.text('Charging revenue from your stations'), findsOneWidget);

    expect(find.text('Top up'), findsNothing);
    expect(find.text('Card number'), findsNothing);
    expect(find.text('Add to wallet'), findsNothing);

    expect(find.text('HISTORY'), findsOneWidget);
  });

  testWidgets('the weekly transfer out fits on a phone beside four figures',
      (tester) async {
    // The owner's balance is swept to their bank every Saturday, so the history
    // carries rows far bigger than a driver's: four digits plus the minus sign
    // next to the longest label on the screen. On the narrowest phone.
    store.load(Wallet.fromJson({
      'balance': 856.01,
      'currency': 'JOD',
      'transactions': [
        {
          'id': 2,
          'amount': -1390.66,
          'method': 'Withdrawal',
          'bookingId': null,
          'description': 'Weekly transfer of your earnings to your bank account',
          'createdAtUtc': '2026-10-30T23:00:00',
        },
        {
          'id': 1,
          'amount': 18.70,
          'method': 'Payout',
          'bookingId': 1117,
          'description': 'Charging revenue from booking #1117 at Arduino Demo: 120 min completed',
          'createdAtUtc': '2026-10-29T08:45:00',
        },
      ],
    }));

    tester.view.physicalSize = const Size(375, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(
      home: WalletPage(title: 'Earnings', canTopUp: false),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Transferred to your bank'), findsOneWidget);
    expect(find.text('− 1390.66'), findsOneWidget);
    expect(find.byIcon(Icons.account_balance_rounded), findsOneWidget);

    // Money in keeps its own row and its own sign.
    expect(find.text('Charging revenue · booking #1117'), findsOneWidget);
    expect(find.text('+ 18.70'), findsOneWidget);
  });

  testWidgets('an empty receive-only wallet says so instead of a blank page',
      (tester) async {
    store.load(Wallet.fromJson({'balance': 0, 'transactions': []}));

    await pumpWallet(
      tester,
      const WalletPage(title: 'Platform wallet', canTopUp: false),
    );

    expect(find.text('0.00'), findsOneWidget);
    expect(find.text('Nothing has come in yet.'), findsOneWidget);
    expect(find.text('HISTORY'), findsNothing);
  });

  testWidgets('a quick amount fills the amount field', (tester) async {
    await pumpWallet(tester, const WalletPage());

    QuickAmountChip chip(int amount) => tester
        .widgetList<QuickAmountChip>(find.byType(QuickAmountChip))
        .firstWhere((chip) => chip.amount == amount);

    expect(chip(5).selected, isFalse);

    await tester.tap(find.widgetWithText(QuickAmountChip, '5'));
    await tester.pump();

    // A chip is drawn selected only when the amount field holds its number,
    // so this proves the tap reached the field.
    expect(chip(5).selected, isTrue);
    expect(chip(3).selected, isFalse);
  });

  testWidgets('the form refuses an empty card before anything is sent',
      (tester) async {
    await pumpWallet(tester, const WalletPage());

    await tester.tap(find.text('Add to wallet'));
    await tester.pumpAndSettle();

    expect(find.text('Enter the number on the card.'), findsOneWidget);
    expect(find.text('How much do you want to add?'), findsOneWidget);
    expect(store.balance, 11.44);
  });
}
