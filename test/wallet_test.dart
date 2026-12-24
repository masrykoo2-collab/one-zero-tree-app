import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/features/wallet/application/wallet_service.dart';
import 'package:one_zero_three_app/features/wallet/presentation/wallet_widgets.dart';

class _FakeWallet implements WalletGateway {
  _FakeWallet({this.snapshot = const WalletSnapshot.unavailable()});

  WalletSnapshot snapshot;
  WalletFailure? redeemFailure;
  String? redeemedCode;

  @override
  Future<WalletSnapshot> fetchWallet() async => snapshot;

  @override
  Future<WalletRedeemResult> redeemCode(String code) async {
    redeemedCode = code;
    final failure = redeemFailure;
    if (failure != null) throw failure;
    return const WalletRedeemResult(balanceEgp: 50, creditedEgp: 50);
  }

  @override
  Future<WalletOrderResult> placeOrderWithWallet({
    required String idempotencyKey,
    required List<Map<String, dynamic>> items,
    required Map<String, dynamic> customer,
    required String locale,
  }) async => const WalletOrderResult(
    orderId: 'order-1',
    referenceId: 'OZT-1',
    subtotalEgp: 240,
    shippingEgp: 75,
    walletDiscountEgp: 50,
    totalEgp: 265,
    walletBalanceEgp: 0,
    replayed: false,
  );
}

Widget _wrap(Widget child, {WalletGateway? wallet}) {
  return ProviderScope(
    overrides: [
      if (wallet != null) walletServiceProvider.overrideWithValue(wallet),
    ],
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  group('expectedWalletDiscount', () {
    test('balance below total discounts the whole balance', () {
      expect(expectedWalletDiscount(balanceEgp: 50, grandTotalEgp: 315), 50);
    });

    test('balance above total discounts only the total', () {
      expect(expectedWalletDiscount(balanceEgp: 500, grandTotalEgp: 315), 315);
    });

    test('zero or negative inputs discount nothing', () {
      expect(expectedWalletDiscount(balanceEgp: 0, grandTotalEgp: 315), 0);
      expect(expectedWalletDiscount(balanceEgp: 50, grandTotalEgp: 0), 0);
      expect(expectedWalletDiscount(balanceEgp: -5, grandTotalEgp: 315), 0);
    });
  });

  group('canUseWallet', () {
    test('guest never uses the wallet, even with a balance', () {
      expect(canUseWallet(isSignedIn: false, balanceEgp: 50), isFalse);
    });

    test('signed-in customer needs a positive balance', () {
      expect(canUseWallet(isSignedIn: true, balanceEgp: 0), isFalse);
      expect(canUseWallet(isSignedIn: true, balanceEgp: 50), isTrue);
    });
  });

  group('walletFailureFor', () {
    test('maps every contract error to a clear message', () {
      expect(
        walletFailureFor(message: 'wallet_auth_required').kind,
        WalletFailureKind.authRequired,
      );
      expect(
        walletFailureFor(message: 'wallet_code_invalid').kind,
        WalletFailureKind.codeInvalid,
      );
      expect(
        walletFailureFor(message: 'wallet_code_already_redeemed').kind,
        WalletFailureKind.codeAlreadyRedeemed,
      );
      expect(
        walletFailureFor(message: 'wallet_insufficient_balance').kind,
        WalletFailureKind.insufficientBalance,
      );
      expect(
        walletFailureFor(message: 'variant_not_found').kind,
        WalletFailureKind.variantNotFound,
      );
      expect(
        walletFailureFor(message: 'validation: phone').kind,
        WalletFailureKind.validation,
      );
    });

    test('missing migration reads as unavailable, not a crash', () {
      for (final code in ['PGRST202', '42883', 'PGRST205', '42P01']) {
        expect(
          walletFailureFor(code: code).kind,
          WalletFailureKind.unavailable,
        );
      }
    });

    test('messages exist in Arabic and English', () {
      for (final failure in [
        walletAuthRequiredFailure,
        walletCodeInvalidFailure,
        walletCodeAlreadyRedeemedFailure,
        walletInsufficientBalanceFailure,
        walletUnavailableFailure,
      ]) {
        expect(failure.message(true), isNotEmpty);
        expect(failure.message(false), isNotEmpty);
        expect(failure.message(true), isNot(failure.message(false)));
      }
    });
  });

  group('code normalization', () {
    test('one103 is well-formed, trimmed and lowercased', () {
      expect(normalizeWalletCode('  ONE103 '), 'one103');
      expect(isWellFormedWalletCode('one103'), isTrue);
      expect(isWellFormedWalletCode('one10'), isFalse);
      expect(isWellFormedWalletCode(''), isFalse);
    });
  });

  group('row parsing', () {
    test('redeem result parses balance and credited amount', () {
      final result = WalletRedeemResult.fromRow({
        'balance_egp': 50,
        'credited_egp': 50,
      });
      expect(result.balanceEgp, 50);
      expect(result.creditedEgp, 50);
    });

    test('order result parses server totals', () {
      final result = WalletOrderResult.fromRow({
        'order_id': 'o1',
        'reference_id': 'OZT-9',
        'subtotal_egp': 240,
        'shipping_egp': 75,
        'wallet_discount_egp': 50,
        'total_egp': 265,
        'wallet_balance_egp': 0,
        'replayed': true,
      });
      expect(result.referenceId, 'OZT-9');
      expect(result.walletDiscountEgp, 50);
      expect(result.totalEgp, 265);
      expect(result.replayed, isTrue);
    });

    test('transaction parses signed amount', () {
      final tx = WalletTransaction.fromRow({
        'id': 't1',
        'type': 'order_discount',
        'amount_egp': -50,
        'balance_after': 0,
        'created_at': '2026-12-24T10:00:00Z',
      });
      expect(tx.amountEgp, -50);
      expect(tx.balanceAfterEgp, 0);
    });
  });

  group('WalletAttemptKeyTracker', () {
    test('same attempt reuses the key, changed data gets a new one', () {
      final tracker = WalletAttemptKeyTracker();
      final first = tracker.keyFor('cart-a');
      expect(tracker.keyFor('cart-a'), first);
      expect(tracker.keyFor('cart-b'), isNot(first));
    });
  });

  group('WalletCheckoutCard', () {
    testWidgets('guest sees nothing', (tester) async {
      await tester.pumpWidget(
        _wrap(
          WalletCheckoutCard(
            isSignedIn: false,
            balanceEgp: 50,
            grandTotalEgp: 315,
            useWallet: false,
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.byType(Switch), findsNothing);
      expect(find.textContaining('المحفظة'), findsNothing);
    });

    testWidgets('zero balance sees nothing', (tester) async {
      await tester.pumpWidget(
        _wrap(
          WalletCheckoutCard(
            isSignedIn: true,
            balanceEgp: 0,
            grandTotalEgp: 315,
            useWallet: false,
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('shows expected 50 discount and total after', (tester) async {
      await tester.pumpWidget(
        _wrap(
          WalletCheckoutCard(
            isSignedIn: true,
            balanceEgp: 50,
            grandTotalEgp: 315,
            useWallet: true,
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.textContaining('50 ج.م'), findsWidgets);
      expect(find.textContaining('265 ج.م'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });
  });

  group('WalletSection', () {
    testWidgets('shows balance, code field and activity', (tester) async {
      final fake = _FakeWallet(
        snapshot: WalletSnapshot(
          balanceEgp: 50,
          transactions: [
            WalletTransaction(
              id: 't1',
              type: 'code_redeem',
              amountEgp: 50,
              balanceAfterEgp: 50,
              code: 'one103',
              createdAt: DateTime.utc(2026, 12, 24),
            ),
          ],
        ),
      );
      await tester.pumpWidget(_wrap(const WalletSection(), wallet: fake));
      await tester.pump();
      expect(find.text('محفظتي'), findsOneWidget);
      expect(find.textContaining('50 ج.م'), findsWidgets);
      expect(find.text('إضافة رصيد بكود'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('unavailable wallet shows a message, no code field', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const WalletSection(), wallet: _FakeWallet()),
      );
      await tester.pump();
      expect(find.textContaining('لسه مش متاحة'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('already-redeemed code shows its clear message', (
      tester,
    ) async {
      final fake = _FakeWallet(
        snapshot: const WalletSnapshot(balanceEgp: 50, transactions: []),
      )..redeemFailure = walletCodeAlreadyRedeemedFailure;
      await tester.pumpWidget(_wrap(const WalletSection(), wallet: fake));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'one103');
      await tester.tap(find.text('إضافة رصيد'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('اتستخدم قبل كده'), findsOneWidget);
    });
  });
}
