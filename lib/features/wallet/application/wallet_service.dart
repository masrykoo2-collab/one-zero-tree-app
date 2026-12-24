import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// محفظة العميل (migration 0015 على نفس Supabase الموقع).
/// العقد الثابت مع السيرفر:
/// - customer_wallets(customer_id, balance_egp)
/// - wallet_transactions(id, customer_id, type, amount_egp,
///   balance_after, code, order_id, reason, created_at)
/// - rpc redeem_wallet_code(p_code) -> [{balance_egp, credited_egp}]
/// - rpc place_order_with_wallet(p_idempotency_key, p_items,
///   p_customer, p_locale) -> [{order_id, reference_id, subtotal_egp,
///   shipping_egp, wallet_discount_egp, total_egp,
///   wallet_balance_egp, replayed}]
/// الخصم الحقيقي بيتحسب ويتخصم ذريًا على السيرفر بس؛ التطبيق بيعرض
/// خصمًا متوقعًا قبل التأكيد ومبيخصمش أي حاجة محليًا.

enum WalletFailureKind {
  authRequired,
  codeInvalid,
  codeAlreadyRedeemed,
  insufficientBalance,
  variantNotFound,
  validation,
  unavailable,
  generic,
}

/// خطأ محفظة برسالة جاهزة للعرض (عربي/إنجليزي)، زي AuthFailure.
class WalletFailure implements Exception {
  const WalletFailure(this.kind, this.arabic, this.english);

  final WalletFailureKind kind;
  final String arabic;
  final String english;

  String message(bool isArabic) => isArabic ? arabic : english;

  @override
  String toString() => arabic;
}

const walletAuthRequiredFailure = WalletFailure(
  WalletFailureKind.authRequired,
  'المحفظة للعملاء المسجلين بس. سجل دخولك الأول.',
  'The wallet is for signed-in customers only. Please sign in first.',
);

const walletCodeInvalidFailure = WalletFailure(
  WalletFailureKind.codeInvalid,
  'الكود ده مش صحيح. راجعه وحاول تاني.',
  'This code is not valid. Check it and try again.',
);

const walletCodeAlreadyRedeemedFailure = WalletFailure(
  WalletFailureKind.codeAlreadyRedeemed,
  'الكود ده اتستخدم قبل كده على حسابك، وبيتضاف مرة واحدة بس.',
  'This code was already redeemed on your account; it can be added once only.',
);

const walletInsufficientBalanceFailure = WalletFailure(
  WalletFailureKind.insufficientBalance,
  'رصيد محفظتك مش كافي لإتمام الطلب بالخصم ده. راجع رصيدك وحاول تاني.',
  'Your wallet balance is not enough for this order discount. Check your balance and try again.',
);

const walletVariantNotFoundFailure = WalletFailure(
  WalletFailureKind.variantNotFound,
  'في منتج في سلتك ما بقاش متاح بنفس الاختيار. راجع السلة وحاول تاني.',
  'An item in your cart is no longer available as selected. Review your cart and try again.',
);

const walletValidationFailure = WalletFailure(
  WalletFailureKind.validation,
  'في بيانات ناقصة أو مش صحيحة في الطلب. راجع بياناتك وحاول تاني.',
  'Some order details are missing or invalid. Review them and try again.',
);

const walletUnavailableFailure = WalletFailure(
  WalletFailureKind.unavailable,
  'المحفظة لسه مش متاحة دلوقتي. حاول تاني بعد شوية.',
  'The wallet is not available yet. Please try again later.',
);

const walletGenericFailure = WalletFailure(
  WalletFailureKind.generic,
  'حصلت مشكلة في المحفظة، حاول تاني بعد شوية.',
  'Something went wrong with the wallet, try again later.',
);

/// تحويل خطأ السيرفر (رسالة/كود PostgREST) لرسالة عميل واضحة.
/// رسائل العقد: wallet_auth_required / wallet_code_invalid /
/// wallet_code_already_redeemed / wallet_insufficient_balance /
/// variant_not_found / validation.
/// أكواد غياب الدالة/الجدول (migration 0015 لسه ما اتطبقتش):
/// PGRST202 و42883 (دالة مش موجودة)، PGRST205 و42P01 (جدول مش موجود).
WalletFailure walletFailureFor({String? message, String? code}) {
  final msg = (message ?? '').toLowerCase();
  if (code == 'PGRST202' ||
      code == '42883' ||
      code == 'PGRST205' ||
      code == '42P01' ||
      msg.contains('could not find the function') ||
      msg.contains('does not exist')) {
    return walletUnavailableFailure;
  }
  if (msg.contains('wallet_code_already_redeemed')) {
    return walletCodeAlreadyRedeemedFailure;
  }
  if (msg.contains('wallet_code_invalid')) return walletCodeInvalidFailure;
  if (msg.contains('wallet_auth_required')) {
    return walletAuthRequiredFailure;
  }
  if (msg.contains('wallet_insufficient_balance')) {
    return walletInsufficientBalanceFailure;
  }
  if (msg.contains('variant_not_found')) return walletVariantNotFoundFailure;
  if (msg.contains('validation')) return walletValidationFailure;
  return walletGenericFailure;
}

/// الخصم المتوقع للعرض قبل التأكيد: الأقل من الرصيد والإجمالي،
/// ومفيش خصم سالب. السيرفر هو اللي بيحسم الرقم الحقيقي.
int expectedWalletDiscount({
  required int balanceEgp,
  required int grandTotalEgp,
}) {
  if (balanceEgp <= 0 || grandTotalEgp <= 0) return 0;
  return balanceEgp < grandTotalEgp ? balanceEgp : grandTotalEgp;
}

/// الضيف ما يستخدمش المحفظة أبدًا، والمسجل برصيد صفر ما يظهرلوش
/// اختيار الخصم أصلًا.
bool canUseWallet({required bool isSignedIn, required int balanceEgp}) =>
    isSignedIn && balanceEgp > 0;

/// تطبيع كود الإضافة: مسافات بتتشال وبيتبعت بحروف صغيرة
/// (الكود one103 ست خانات).
String normalizeWalletCode(String input) => input.trim().toLowerCase();

bool isWellFormedWalletCode(String input) =>
    RegExp(r'^[a-z0-9]{6}$').hasMatch(normalizeWalletCode(input));

int _asInt(Object? value) => switch (value) {
  int v => v,
  num v => v.round(),
  String v => int.tryParse(v) ?? (double.tryParse(v)?.round() ?? 0),
  _ => 0,
};

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amountEgp,
    required this.balanceAfterEgp,
    this.code,
    this.orderId,
    this.reason,
    this.createdAt,
  });

  final String id;
  final String type;

  /// مبلغ موقّع: موجب للإضافة وسالب للخصم.
  final int amountEgp;
  final int balanceAfterEgp;
  final String? code;
  final String? orderId;
  final String? reason;
  final DateTime? createdAt;

  factory WalletTransaction.fromRow(Map<String, dynamic> row) {
    String? text(String key) {
      final value = (row[key] as String?)?.trim();
      return (value == null || value.isEmpty) ? null : value;
    }

    return WalletTransaction(
      id: text('id') ?? '',
      type: text('type') ?? '',
      amountEgp: _asInt(row['amount_egp']),
      balanceAfterEgp: _asInt(row['balance_after']),
      code: text('code'),
      orderId: text('order_id'),
      reason: text('reason'),
      createdAt: DateTime.tryParse('${row['created_at'] ?? ''}'),
    );
  }
}

/// لقطة المحفظة للعرض. isAvailable=false معناها migration لسه مش
/// مطبقة أو الخدمة مش واصلة — الشاشة تعرض «لسه مش متاحة» من غير
/// ما تتكسر، والرصيد صفر فاختيار الخصم ما يظهرش في إتمام الطلب.
class WalletSnapshot {
  const WalletSnapshot({
    required this.balanceEgp,
    required this.transactions,
    this.isAvailable = true,
  });

  const WalletSnapshot.unavailable()
    : balanceEgp = 0,
      transactions = const [],
      isAvailable = false;

  final int balanceEgp;
  final List<WalletTransaction> transactions;
  final bool isAvailable;
}

class WalletRedeemResult {
  const WalletRedeemResult({
    required this.balanceEgp,
    required this.creditedEgp,
  });

  final int balanceEgp;
  final int creditedEgp;

  factory WalletRedeemResult.fromRow(Map<String, dynamic> row) =>
      WalletRedeemResult(
        balanceEgp: _asInt(row['balance_egp']),
        creditedEgp: _asInt(row['credited_egp']),
      );
}

/// نتيجة place_order_with_wallet — كل الأرقام من السيرفر،
/// وهي اللي بتتعرض في الإيصال وواتساب.
class WalletOrderResult {
  const WalletOrderResult({
    required this.orderId,
    required this.referenceId,
    required this.subtotalEgp,
    required this.shippingEgp,
    required this.walletDiscountEgp,
    required this.totalEgp,
    required this.walletBalanceEgp,
    required this.replayed,
  });

  final String orderId;
  final String referenceId;
  final int subtotalEgp;
  final int shippingEgp;
  final int walletDiscountEgp;
  final int totalEgp;
  final int walletBalanceEgp;
  final bool replayed;

  factory WalletOrderResult.fromRow(Map<String, dynamic> row) =>
      WalletOrderResult(
        orderId: '${row['order_id'] ?? ''}',
        referenceId: '${row['reference_id'] ?? ''}',
        subtotalEgp: _asInt(row['subtotal_egp']),
        shippingEgp: _asInt(row['shipping_egp']),
        walletDiscountEgp: _asInt(row['wallet_discount_egp']),
        totalEgp: _asInt(row['total_egp']),
        walletBalanceEgp: _asInt(row['wallet_balance_egp']),
        replayed: row['replayed'] == true,
      );
}

/// مفتاح idempotency ثابت لمحاولة الإرسال الواحدة: إعادة الضغط
/// أو إعادة المحاولة بنفس بيانات الطلب تستخدم نفس المفتاح فالسيرفر
/// ما يخصمش مرتين، وأي تغيير في البيانات يعمل مفتاح جديد.
class WalletAttemptKeyTracker {
  String? _fingerprint;
  String? _key;

  String keyFor(String fingerprint) {
    if (_key == null || _fingerprint != fingerprint) {
      _fingerprint = fingerprint;
      _key = newWalletIdempotencyKey();
    }
    return _key!;
  }
}

String newWalletIdempotencyKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return 'app-wallet-${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}

/// واجهة المحفظة — الشاشات بتكلمها بس، والاختبارات/السكرينشوتات
/// بيبدّلوها بنسخة تجريبية عن طريق walletServiceProvider.
abstract interface class WalletGateway {
  /// رصيد العميل المسجل وحركاته. الضيف/غياب الـmigration يرجعوا
  /// WalletSnapshot.unavailable من غير استثناء يكسر الشاشة.
  Future<WalletSnapshot> fetchWallet();

  /// استرداد كود إضافة رصيد. يرمي WalletFailure برسالة واضحة.
  Future<WalletRedeemResult> redeemCode(String code);

  /// إنشاء الطلب وخصم المحفظة ذريًا على السيرفر.
  /// يرمي WalletFailure والسلة تفضل زي ما هي عند العميل.
  Future<WalletOrderResult> placeOrderWithWallet({
    required String idempotencyKey,
    required List<Map<String, dynamic>> items,
    required Map<String, dynamic> customer,
    required String locale,
  });
}

final walletServiceProvider = Provider<WalletGateway>(
  (ref) => const SupabaseWalletService(),
);

class SupabaseWalletService implements WalletGateway {
  const SupabaseWalletService();

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<WalletSnapshot> fetchWallet() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return const WalletSnapshot.unavailable();
    }
    try {
      final walletRow = await client
          .from('customer_wallets')
          .select('balance_egp')
          .eq('customer_id', user.id)
          .maybeSingle();
      final rows = await client
          .from('wallet_transactions')
          .select(
            'id, type, amount_egp, balance_after, code, order_id, '
            'reason, created_at',
          )
          .eq('customer_id', user.id)
          .order('created_at', ascending: false)
          .limit(10);
      return WalletSnapshot(
        balanceEgp: _asInt(walletRow?['balance_egp']),
        transactions: [
          for (final row in rows as List)
            WalletTransaction.fromRow(Map<String, dynamic>.from(row as Map)),
        ],
      );
    } catch (_) {
      // migration 0015 لسه مش مطبقة أو الشبكة واقعة: المحفظة
      // «لسه مش متاحة» والشاشة تكمل عادي.
      return const WalletSnapshot.unavailable();
    }
  }

  @override
  Future<WalletRedeemResult> redeemCode(String code) async {
    final client = _client;
    if (client == null) throw walletUnavailableFailure;
    if (client.auth.currentUser == null) throw walletAuthRequiredFailure;
    final normalized = normalizeWalletCode(code);
    if (!isWellFormedWalletCode(normalized)) {
      throw walletCodeInvalidFailure;
    }
    try {
      final result = await client.rpc(
        'redeem_wallet_code',
        params: {'p_code': normalized},
      );
      final row = _firstRow(result);
      if (row == null) throw walletGenericFailure;
      return WalletRedeemResult.fromRow(row);
    } on WalletFailure {
      rethrow;
    } on PostgrestException catch (e) {
      throw walletFailureFor(message: e.message, code: e.code);
    } catch (_) {
      throw walletGenericFailure;
    }
  }

  @override
  Future<WalletOrderResult> placeOrderWithWallet({
    required String idempotencyKey,
    required List<Map<String, dynamic>> items,
    required Map<String, dynamic> customer,
    required String locale,
  }) async {
    final client = _client;
    if (client == null) throw walletUnavailableFailure;
    if (client.auth.currentUser == null) throw walletAuthRequiredFailure;
    try {
      final result = await client.rpc(
        'place_order_with_wallet',
        params: {
          'p_idempotency_key': idempotencyKey,
          'p_items': items,
          'p_customer': customer,
          'p_locale': locale,
        },
      );
      final row = _firstRow(result);
      if (row == null) throw walletGenericFailure;
      return WalletOrderResult.fromRow(row);
    } on WalletFailure {
      rethrow;
    } on PostgrestException catch (e) {
      throw walletFailureFor(message: e.message, code: e.code);
    } catch (_) {
      throw walletGenericFailure;
    }
  }

  Map<String, dynamic>? _firstRow(Object? result) {
    if (result is List && result.isNotEmpty && result.first is Map) {
      return Map<String, dynamic>.from(result.first as Map);
    }
    if (result is Map) return Map<String, dynamic>.from(result);
    return null;
  }
}
