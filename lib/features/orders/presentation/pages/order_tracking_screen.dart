import 'dart:async';
import 'dart:ui' as ui;
import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/account/application/account_models.dart';
import '../../../../features/account/application/auth_service.dart';
import '../../../../features/cart/presentation/pages/cart_screen.dart'
    show moneyText;
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/responsive_content.dart';

/// آخر طلب اتحفظ على الجهاز ده من شاشة إتمام الشراء.
/// نفس مفتاح LocalOrderDraftRepository — لو اتغير هناك لازم يتغير هنا،
/// أو يتوفر load() في الريبو ونستخدمه بدل القراءة المباشرة.
const String _lastOrderStorageKey = 'last_demo_order_draft';

class _LocalOrder {
  const _LocalOrder({
    required this.id,
    required this.createdAt,
    required this.fullName,
    required this.phoneNumber,
    required this.address,
    required this.total,
    required this.itemsCount,
    required this.piecesCount,
  });

  final String id;
  final DateTime? createdAt;
  final String fullName;
  final String phoneNumber;
  final String address;
  final int total;
  final int itemsCount;
  final int piecesCount;

  static _LocalOrder? tryParse(String? serialized) {
    if (serialized == null || serialized.isEmpty) return null;
    try {
      final decoded = jsonDecode(serialized);
      if (decoded is! Map<String, dynamic>) return null;
      final items = decoded['items'];
      var pieces = 0;
      var itemLines = 0;
      if (items is List) {
        itemLines = items.length;
        for (final item in items) {
          if (item is Map && item['quantity'] is int) {
            pieces += item['quantity'] as int;
          }
        }
      }
      return _LocalOrder(
        id: decoded['id']?.toString() ?? '',
        createdAt: DateTime.tryParse(decoded['createdAt']?.toString() ?? ''),
        fullName: decoded['fullName']?.toString() ?? '',
        phoneNumber: decoded['phoneNumber']?.toString() ?? '',
        address: decoded['address']?.toString() ?? '',
        total: decoded['total'] is int ? decoded['total'] as int : 0,
        itemsCount: itemLines,
        piecesCount: pieces,
      );
    } on FormatException {
      return null;
    }
  }
}

/// تتبع الطلبات:
/// - الضغط على طلب في «طلباتي» بيفتح الشاشة دي برقمه المرجعي، وحالته
///   بتتحدث مباشرة من قاعدة البيانات (تحديث تلقائي كل 15 ثانية).
/// - العميل المسجل من غير رقم طلب بيشوف قائمة طلباته.
/// - الضيف يقدر يدور برقم الطلب والتليفون؛ الطلب المحفوظ على الجهاز
///   بيظهر، وطلبات الحساب بتظهر بعد تسجيل الدخول (RLS).
class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, this.initialReference});

  /// رقم الطلب المرجعي لما الشاشة تتفتح من الضغط على طلب في «طلباتي».
  final String? initialReference;

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _orderController = TextEditingController();
  final _phoneController = TextEditingController();

  _LocalOrder? _localOrder;
  bool _searched = false;
  bool _foundLocalMatch = false;
  bool _searching = false;

  // التتبع المباشر لطلب معين.
  String? _liveReference;
  Map<String, dynamic>? _liveOrder;
  List<Map<String, dynamic>> _liveItems = const [];
  bool _liveLoading = false;
  bool _liveNotFound = false;
  bool _returnBusy = false;
  DateTime? _liveUpdatedAt;
  Timer? _pollTimer;

  // قائمة طلبات العميل المسجل.
  List<Map<String, dynamic>>? _myOrders;

  bool get _signedIn => AuthService.currentUser != null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLocalOrder());
    final reference = widget.initialReference?.trim() ?? '';
    if (reference.isNotEmpty) {
      _orderController.text = reference;
      unawaited(_startLiveTracking(reference));
    } else if (_signedIn) {
      unawaited(_loadMyOrders());
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _orderController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadLocalOrder() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _localOrder = _LocalOrder.tryParse(
        preferences.getString(_lastOrderStorageKey),
      );
    });
  }

  Future<void> _loadMyOrders() async {
    final orders = await AuthService.fetchMyOrders();
    if (!mounted) return;
    setState(() => _myOrders = orders);
  }

  /// بدء/إعادة التتبع المباشر: جلب فوري + تحديث تلقائي كل 15 ثانية
  /// طول ما الشاشة مفتوحة والطلب لسه ما وصلش لحالة نهائية.
  Future<void> _startLiveTracking(String reference) async {
    _pollTimer?.cancel();
    setState(() {
      _liveReference = reference;
      _liveLoading = true;
      _liveNotFound = false;
    });
    await _refreshLiveOrder();
    if (!mounted) return;
    _pollTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(_refreshLiveOrder()),
    );
  }

  Future<void> _refreshLiveOrder() async {
    final reference = _liveReference;
    if (reference == null) return;
    final order = await AuthService.fetchOrderByReference(reference);
    if (!mounted || _liveReference != reference) return;
    if (order == null) {
      setState(() {
        _liveLoading = false;
        _liveNotFound = true;
        _liveOrder = null;
      });
      _pollTimer?.cancel();
      return;
    }
    final items = await AuthService.fetchOrderItems('${order['id']}');
    if (!mounted || _liveReference != reference) return;
    setState(() {
      _liveOrder = order;
      _liveItems = items;
      _liveLoading = false;
      _liveNotFound = false;
      _liveUpdatedAt = DateTime.now();
    });
    final status = '${order['status'] ?? ''}';
    if (status == 'delivered' || status == 'cancelled') {
      _pollTimer?.cancel();
    }
  }

  /// طلب مرتجع من الطلب نفسه بعد التوصيل: تأكيد الأول، وبعدين
  /// الحالة بتتغير فعليًا في قاعدة البيانات (RPC) وبتتحدث الشاشة.
  Future<void> _confirmRequestReturn() async {
    final reference = _liveReference;
    if (reference == null || _returnBusy) return;
    final strings = AppStrings.of(context);
    final ar = strings.isArabic;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ar ? 'طلب مرتجع؟' : 'Request a return?'),
        content: Text(
          ar
              ? 'هنسجل طلب مرتجع للطلب $reference والمتجر هيتواصل معاك لترتيب الاستلام. المرتجع متاح خلال 14 يوم من الاستلام والمنتج بحالته الأصلية.'
              : 'We will register a return for order $reference and the store will contact you to arrange pickup. Returns are available within 14 days of delivery with the item in its original condition.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(ar ? 'طلب مرتجع' : 'Request return'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _returnBusy = true);
    try {
      await AuthService.requestReturn(reference);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ar
                ? 'تم تسجيل طلب المرتجع، المتجر هيتواصل معاك.'
                : 'Return requested, the store will contact you.',
          ),
        ),
      );
      await _refreshLiveOrder();
    } on AuthFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message(ar))));
      }
    } finally {
      if (mounted) setState(() => _returnBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final localOrder = _localOrder;
    final showLive = _liveReference != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: showLive ? strings.trackOrder : strings.myOrders,
              showBack: true,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: ResponsiveContent(
                maxWidth: 760,
                padding: EdgeInsets.zero,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.medium,
                    AppSpacing.xSmall,
                    AppSpacing.medium,
                    AppSpacing.large,
                  ),
                  children: [
                    if (showLive) ...[
                      _LiveOrderCard(
                        strings: strings,
                        reference: _liveReference!,
                        order: _liveOrder,
                        items: _liveItems,
                        loading: _liveLoading,
                        notFound: _liveNotFound,
                        updatedAt: _liveUpdatedAt,
                        onRefresh: () => unawaited(_refreshLiveOrder()),
                        returnBusy: _returnBusy,
                        onRequestReturn: _confirmRequestReturn,
                      ),
                      const SizedBox(height: AppSpacing.small),
                    ] else if (!_signedIn) ...[
                      // «طلباتي» للمسجلين بس: اللي مش مسجل بيتطلب منه
                      // تسجيل الدخول عشان يشوف طلباته ويتتبعها.
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.medium),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.myOrders,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xSmall),
                              Text(
                                strings.isArabic
                                    ? 'سجل دخول عشان تشوف طلباتك اللي فاتت وتتتبع طلبك الحالي مباشرة.'
                                    : 'Sign in to see your past orders and track your current order live.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AppColors.secondaryText),
                              ),
                              const SizedBox(height: AppSpacing.small),
                              PrimaryButton(
                                label: strings.isArabic
                                    ? 'تسجيل الدخول'
                                    : 'Sign in',
                                icon: Icons.person_outline,
                                onPressed: () => context.go('/account'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.small),
                    ] else ...[
                      _MyOrdersCard(
                        strings: strings,
                        orders: _myOrders,
                        onRefresh: () => unawaited(_loadMyOrders()),
                        onTapOrder: (reference) =>
                            unawaited(_startLiveTracking(reference)),
                      ),
                      const SizedBox(height: AppSpacing.small),
                    ],
                    if (localOrder != null && !showLive) ...[
                      _LocalOrderCard(order: localOrder),
                      const SizedBox(height: AppSpacing.small),
                    ],
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.medium),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.isArabic
                                    ? 'تتبع طلب برقم الطلب'
                                    : 'Track by order number',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.small),
                              TextFormField(
                                controller: _orderController,
                                decoration: InputDecoration(
                                  labelText: strings.orderNumber,
                                ),
                                validator: _required,
                              ),
                              const SizedBox(height: AppSpacing.small),
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                decoration: InputDecoration(
                                  labelText: strings.phoneNumber,
                                ),
                                validator: _required,
                              ),
                              const SizedBox(height: AppSpacing.medium),
                              PrimaryButton(
                                label: strings.track,
                                icon: Icons.local_shipping_outlined,
                                isLoading: _searching,
                                onPressed: _searching ? null : _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_searched && !_foundLocalMatch && !showLive) ...[
                      const SizedBox(height: AppSpacing.small),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.medium),
                          child: Text(
                            strings.isArabic
                                ? 'مش لاقيين طلب بالبيانات دي على الجهاز ده. لو طلبت وانت مسجل دخول، طلبك هيظهر في «طلباتي» فوق وحالته بتتحدث مباشرة. طلبات الضيف تأكيدها ومتابعتها من المتجر عبر واتساب.'
                                : 'No order with these details on this device. If you ordered while signed in, it appears under "My orders" above with live status. Guest orders are confirmed and followed up by the store on WhatsApp.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.secondaryText),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.of(context).requiredField;
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final enteredId = _orderController.text.trim();
    final enteredPhone = _phoneController.text.replaceAll(RegExp(r'\D'), '');

    setState(() => _searching = true);
    // طلب مربوط بالحساب: حالته المباشرة من قاعدة البيانات (RLS بتخلي
    // العميل يشوف طلباته هو بس، فمطابقة التليفون تأكيد إضافي).
    final order = await AuthService.fetchOrderByReference(enteredId);
    if (!mounted) return;
    setState(() => _searching = false);
    if (order != null) {
      final orderPhone = '${order['customer_phone'] ?? ''}'.replaceAll(
        RegExp(r'\D'),
        '',
      );
      final normalizedEntered = normalizeEgyptianPhone(enteredPhone);
      final normalizedOrder = normalizeEgyptianPhone(orderPhone);
      if (normalizedEntered != null &&
          normalizedOrder != null &&
          normalizedEntered == normalizedOrder) {
        setState(() {
          _searched = true;
          _foundLocalMatch = true;
        });
        await _startLiveTracking(enteredId);
        return;
      }
    }

    final localOrder = _localOrder;
    final localPhone =
        localOrder?.phoneNumber.replaceAll(RegExp(r'\D'), '') ?? '';
    setState(() {
      _searched = true;
      _foundLocalMatch =
          localOrder != null &&
          (localOrder.id == enteredId ||
              'OZT-APP-${localOrder.id}' == enteredId) &&
          localPhone.isNotEmpty &&
          (localPhone == enteredPhone ||
              normalizeEgyptianPhone(localPhone) ==
                  normalizeEgyptianPhone(enteredPhone));
    });

    if (_foundLocalMatch) {
      final strings = AppStrings.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.isArabic
                ? 'ده آخر طلب محفوظ على الجهاز ده، وحالته فوق.'
                : 'This is the last order saved on this device, shown above.',
          ),
        ),
      );
    }
  }
}

/// قائمة طلبات العميل المسجل؛ الضغط على طلب يفتح تتبعه المباشر.
class _MyOrdersCard extends StatelessWidget {
  const _MyOrdersCard({
    required this.strings,
    required this.orders,
    required this.onRefresh,
    required this.onTapOrder,
  });

  final AppStrings strings;
  final List<Map<String, dynamic>>? orders;
  final VoidCallback onRefresh;
  final ValueChanged<String> onTapOrder;

  @override
  Widget build(BuildContext context) {
    final ar = strings.isArabic;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.myOrders,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: ar ? 'تحديث' : 'Refresh',
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh, size: 20),
                ),
              ],
            ),
            if (orders == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.small),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (orders!.isEmpty)
              Text(
                ar
                    ? 'لسه مفيش طلبات مربوطة بحسابك.'
                    : 'No orders linked to your account yet.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.secondaryText),
              )
            else
              for (final order in orders!)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.receipt_long_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text('${order['reference_id'] ?? ''}'),
                  subtitle: Text(
                    '${_statusLabel(strings, '${order['status'] ?? ''}')}'
                    '${order['created_at'] == null ? '' : ' • ${'${order['created_at']}'.substring(0, 10)}'}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${order['total_egp'] ?? ''} ${ar ? 'ج.م' : 'EGP'}',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Icon(
                        Directionality.of(context) == ui.TextDirection.rtl
                            ? Icons.chevron_left
                            : Icons.chevron_right,
                        color: AppColors.secondaryText,
                      ),
                    ],
                  ),
                  onTap: () => onTapOrder('${order['reference_id'] ?? ''}'),
                ),
          ],
        ),
      ),
    );
  }
}

String _statusLabel(AppStrings strings, String status) {
  final ar = strings.isArabic;
  return switch (status) {
    'pending' => ar ? 'قيد التأكيد' : 'Pending',
    'confirmed' => strings.orderConfirmed,
    'preparing' => strings.orderPreparing,
    'shipped' => ar ? 'تم الشحن' : 'Shipped',
    'delivered' => strings.orderDelivered,
    'return_requested' => ar ? 'تم طلب المرتجع' : 'Return requested',
    'returned' => ar ? 'تم المرتجع' : 'Returned',
    'cancelled' => ar ? 'ملغي' : 'Cancelled',
    _ => status,
  };
}

/// كارت التتبع المباشر: الحالة الحالية من قاعدة البيانات + خط زمني
/// + منتجات الطلب والإجمالي، وبيتحدث تلقائيًا.
class _LiveOrderCard extends StatelessWidget {
  const _LiveOrderCard({
    required this.strings,
    required this.reference,
    required this.order,
    required this.items,
    required this.loading,
    required this.notFound,
    required this.updatedAt,
    required this.onRefresh,
    required this.returnBusy,
    required this.onRequestReturn,
  });

  final AppStrings strings;
  final String reference;
  final Map<String, dynamic>? order;
  final List<Map<String, dynamic>> items;
  final bool loading;
  final bool notFound;
  final DateTime? updatedAt;
  final VoidCallback onRefresh;
  final bool returnBusy;
  final VoidCallback onRequestReturn;

  @override
  Widget build(BuildContext context) {
    final ar = strings.isArabic;
    final order = this.order;
    final status = '${order?['status'] ?? ''}';
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xSmall),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: AppRadii.buttonBorderRadius,
                  ),
                  child: const Icon(
                    Icons.local_shipping_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.trackOrder,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${strings.orderNumber}: $reference',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ),
                if (order != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (isCancelledStatus(status)
                                  ? const Color(0xFFDC2626)
                                  : AppColors.primary)
                              .withValues(alpha: 0.1),
                      borderRadius: AppRadii.pillBorderRadius,
                    ),
                    child: Text(
                      _statusLabel(strings, status),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: isCancelledStatus(status)
                            ? const Color(0xFFDC2626)
                            : AppColors.primaryHover,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: ar ? 'تحديث' : 'Refresh',
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh, size: 20),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.small),
            if (loading && order == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.medium),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (notFound || order == null)
              Text(
                ar
                    ? 'مش لاقيين الطلب ده مربوط بحسابك. لو طلبت كضيف، تأكيد الطلب ومتابعته من المتجر عبر واتساب، أو سجل دخول بنفس الحساب اللي طلبت بيه.'
                    : 'This order is not linked to your account. Guest orders are confirmed and followed up by the store on WhatsApp, or sign in with the account you ordered with.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.secondaryText),
              )
            else ...[
              if (order['created_at'] != null)
                _DetailRow(
                  label: ar ? 'تاريخ الطلب' : 'Order date',
                  value: DateFormat.yMMMd(localeTag).add_jm().format(
                    DateTime.parse('${order['created_at']}').toLocal(),
                  ),
                ),
              for (final item in items)
                _DetailRow(
                  label: ar
                      ? '${item['product_name_ar'] ?? item['product_name_en'] ?? ''}'
                      : '${item['product_name_en'] ?? item['product_name_ar'] ?? ''}',
                  value:
                      '× ${item['quantity']} • '
                      '${moneyText(context, (item['unit_price_egp'] as num?)?.toInt() ?? 0)}',
                ),
              _DetailRow(
                label: strings.subtotal,
                value: moneyText(
                  context,
                  (order['subtotal_egp'] as num?)?.toInt() ?? 0,
                ),
              ),
              _DetailRow(
                label: ar ? 'الشحن' : 'Shipping',
                value: moneyText(
                  context,
                  (order['shipping_egp'] as num?)?.toInt() ?? 0,
                ),
              ),
              _DetailRow(
                label: ar ? 'الإجمالي' : 'Total',
                value: moneyText(
                  context,
                  (order['total_egp'] as num?)?.toInt() ?? 0,
                ),
                emphasized: true,
              ),
              if ('${order['customer_full_name'] ?? ''}'.isNotEmpty)
                _DetailRow(
                  label: strings.fullName,
                  value: '${order['customer_full_name']}',
                ),
              if ('${order['address_line1'] ?? ''}'.isNotEmpty)
                _DetailRow(
                  label: strings.address,
                  value: [
                    '${order['city'] ?? ''}',
                    '${order['address_line1']}',
                  ].where((part) => part.isNotEmpty).join(' - '),
                ),
              const Divider(height: AppSpacing.large),
              if (isCancelledStatus(status))
                Row(
                  children: [
                    const Icon(Icons.cancel_outlined, color: Color(0xFFDC2626)),
                    const SizedBox(width: AppSpacing.small),
                    Expanded(
                      child: Text(
                        ar
                            ? 'الطلب ده اتلغى. لو ده مش بطلبك، تواصل مع المتجر على واتساب.'
                            : 'This order was cancelled. If that was not you, contact the store on WhatsApp.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                )
              else
                _TrackingTimeline(
                  strings: strings,
                  completedStages: completedStagesForStatus(status),
                ),
              if (status == 'delivered') ...[
                const SizedBox(height: AppSpacing.medium),
                OutlinedButton.icon(
                  onPressed: returnBusy ? null : onRequestReturn,
                  icon: returnBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.assignment_return_outlined),
                  label: Text(ar ? 'طلب مرتجع' : 'Request a return'),
                ),
                const SizedBox(height: AppSpacing.xSmall),
                Text(
                  ar
                      ? 'المرتجع متاح خلال 14 يوم من الاستلام.'
                      : 'Returns are available within 14 days of delivery.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.secondaryText),
                ),
              ] else if (status == 'return_requested' ||
                  status == 'returned') ...[
                const SizedBox(height: AppSpacing.medium),
                Row(
                  children: [
                    const Icon(
                      Icons.assignment_return_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.small),
                    Expanded(
                      child: Text(
                        status == 'returned'
                            ? (ar
                                  ? 'المرتجع تم واستلمنا المنتج.'
                                  : 'Return completed, we received the item.')
                            : (ar
                                  ? 'تم تسجيل طلب المرتجع، المتجر هيتواصل معاك لترتيب الاستلام.'
                                  : 'Return requested, the store will contact you to arrange pickup.'),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ],
              if (updatedAt != null) ...[
                const SizedBox(height: AppSpacing.small),
                Text(
                  ar
                      ? 'آخر تحديث: ${DateFormat.jms(localeTag).format(updatedAt!)} — الحالة بتتحدث تلقائيًا.'
                      : 'Last updated: ${DateFormat.jms(localeTag).format(updatedAt!)} — status updates automatically.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.secondaryText),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _LocalOrderCard extends StatelessWidget {
  const _LocalOrderCard({required this.order});

  final _LocalOrder order;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final createdAt = order.createdAt?.toLocal();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xSmall),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: AppRadii.buttonBorderRadius,
                  ),
                  child: const Icon(
                    Icons.receipt_long_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.isArabic
                            ? 'آخر طلب من الجهاز ده'
                            : 'Last order from this device',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${strings.orderNumber}: ${order.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: AppRadii.pillBorderRadius,
                  ),
                  child: Text(
                    strings.orderReceived,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.primaryHover,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.small),
            if (createdAt != null)
              _DetailRow(
                label: strings.isArabic ? 'تاريخ الطلب' : 'Order date',
                value: DateFormat.yMMMd(localeTag).add_jm().format(createdAt),
              ),
            _DetailRow(
              label: strings.isArabic ? 'المنتجات' : 'Items',
              value: strings.isArabic
                  ? '${order.itemsCount} منتج (${order.piecesCount} قطعة)'
                  : '${order.itemsCount} items (${order.piecesCount} pieces)',
            ),
            _DetailRow(
              label: strings.isArabic ? 'الإجمالي' : 'Total',
              value: moneyText(context, order.total),
              emphasized: true,
            ),
            if (order.fullName.isNotEmpty)
              _DetailRow(label: strings.fullName, value: order.fullName),
            if (order.address.isNotEmpty)
              _DetailRow(label: strings.address, value: order.address),
            const Divider(height: AppSpacing.large),
            _TrackingTimeline(strings: strings, completedStages: 1),
            const SizedBox(height: AppSpacing.small),
            Text(
              strings.isArabic
                  ? 'الطلب اتبعت للمتجر عبر واتساب واتحفظ على الجهاز ده. تأكيد الطلب ومتابعة حالته النهائية بيكونوا من المتجر عبر واتساب.'
                  : 'This order was sent to the store on WhatsApp and saved on this device. Final confirmation and status updates come from the store on WhatsApp.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleSmall
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xSmall),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.secondaryText),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: style?.copyWith(
                color: emphasized ? AppColors.primary : null,
                fontWeight: emphasized ? FontWeight.w700 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingTimeline extends StatelessWidget {
  const _TrackingTimeline({
    required this.strings,
    required this.completedStages,
  });

  final AppStrings strings;

  /// عدد المراحل اللي خلصت فعلًا؛ الباقي لسه.
  final int completedStages;

  @override
  Widget build(BuildContext context) {
    final stages = [
      strings.orderReceived,
      strings.orderConfirmed,
      strings.orderPreparing,
      strings.orderOutForDelivery,
      strings.orderDelivered,
    ];
    return Column(
      children: [
        for (var index = 0; index < stages.length; index++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: index < completedStages
                          ? AppColors.primary
                          : AppColors.card,
                      border: Border.all(
                        color: index < completedStages
                            ? AppColors.primary
                            : AppColors.cardBorder,
                        width: 2,
                      ),
                    ),
                    child: index < completedStages
                        ? const Icon(
                            Icons.check,
                            size: 14,
                            color: AppColors.onPrimary,
                          )
                        : null,
                  ),
                  if (index < stages.length - 1)
                    Container(
                      width: 2,
                      height: 30,
                      color: index < completedStages - 1
                          ? AppColors.primary
                          : AppColors.cardBorder,
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.medium),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    stages[index],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: index < completedStages
                          ? AppColors.primaryText
                          : AppColors.secondaryText,
                      fontWeight: index < completedStages
                          ? FontWeight.w700
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
