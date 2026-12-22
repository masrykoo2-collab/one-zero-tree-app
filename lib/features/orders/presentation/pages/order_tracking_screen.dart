import 'dart:async';
import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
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

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key});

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

  @override
  void initState() {
    super.initState();
    unawaited(_loadLocalOrder());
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

  @override
  void dispose() {
    _orderController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final localOrder = _localOrder;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: strings.trackOrder,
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
                    if (localOrder != null) ...[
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
                                onPressed: _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_searched && !_foundLocalMatch) ...[
                      const SizedBox(height: AppSpacing.small),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.medium),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.trackingNotConfigured,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AppColors.secondaryText),
                              ),
                              const SizedBox(height: AppSpacing.medium),
                              _TrackingTimeline(
                                strings: strings,
                                completedStages: 0,
                              ),
                            ],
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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final localOrder = _localOrder;
    final enteredId = _orderController.text.trim();
    final enteredPhone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final localPhone =
        localOrder?.phoneNumber.replaceAll(RegExp(r'\D'), '') ?? '';

    setState(() {
      _searched = true;
      _foundLocalMatch =
          localOrder != null &&
          localOrder.id == enteredId &&
          localPhone.isNotEmpty &&
          localPhone == enteredPhone;
    });

    if (_foundLocalMatch) {
      // الطلب المحلي ظاهر فوق أصلًا؛ نأكد للمستخدم إنه هو ده.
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
