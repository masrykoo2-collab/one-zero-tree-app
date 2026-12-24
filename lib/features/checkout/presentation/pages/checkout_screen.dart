import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:async';

import '../../../../core/localization/app_strings.dart';
import '../../../../features/account/application/account_models.dart';
import '../../../../features/account/application/auth_service.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/application/cart_provider.dart';
import '../../../../features/cart/domain/entities/cart_line.dart';
import '../../../../features/cart/presentation/pages/cart_screen.dart'
    show freeShippingThresholdEgp, moneyText, shippingForSubtotal;
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../../application/order_draft_provider.dart';
import '../../data/repositories/supabase_order_recorder.dart';
import '../../domain/entities/order_draft.dart';
import '../../domain/entities/order_receipt.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  bool _saving = false;

  /// العنوان الافتراضي المحفوظ للعميل المسجل (لو موجود): بيظهر مقفول
  /// بدل خانات الاسم/التليفون/العنوان، والفورم ما بيفتحش إلا بزرار
  /// «إضافة عنوان تاني».
  CustomerAddress? _savedAddress;
  bool _useNewAddress = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSavedAddress());
  }

  Future<void> _loadSavedAddress() async {
    final user = AuthService.currentUser;
    if (user == null) return;
    final addresses = await AuthService.fetchAddresses();
    if (!mounted) return;
    if (addresses.isNotEmpty) {
      final saved = addresses.firstWhere(
        (address) => address.isDefault,
        orElse: () => addresses.first,
      );
      setState(() {
        _savedAddress = saved;
        _useNewAddress = false;
        _applyAddress(saved);
      });
      return;
    }
    // مسجل من غير عنوان محفوظ: نعبّي الاسم والتليفون من حسابه.
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final name = ((meta['full_name'] ?? meta['name']) as String?)?.trim();
    final phone = (meta['phone'] as String?)?.trim();
    setState(() {
      if (name != null && name.isNotEmpty) _nameController.text = name;
      if (phone != null && phone.isNotEmpty) _phoneController.text = phone;
    });
  }

  void _applyAddress(CustomerAddress address) {
    _nameController.text = address.fullName;
    _phoneController.text = address.phone;
    _addressController.text = address.displayLine;
  }

  void _openNewAddressForm() {
    setState(() {
      _useNewAddress = true;
      _nameController.clear();
      _phoneController.clear();
      _addressController.clear();
    });
  }

  void _useSavedAddress() {
    final saved = _savedAddress;
    if (saved == null) return;
    setState(() {
      _useNewAddress = false;
      _applyAddress(saved);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final lines = ref.watch(cartProvider);
    final subtotal = ref.watch(cartTotalProvider);
    final shipping = shippingForSubtotal(subtotal);
    final grandTotal = subtotal + shipping;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppHeader(
              title: strings.checkoutTitle,
              showBack: true,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: lines.isEmpty
                  ? EmptyState(
                      title: strings.emptyCartTitle,
                      message: strings.emptyCartBody,
                      actionLabel: strings.browseProducts,
                      onAction: () => context.go('/home'),
                    )
                  : ResponsiveContent(
                      maxWidth: 760,
                      padding: EdgeInsets.zero,
                      child: Form(
                        key: _formKey,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.medium,
                            AppSpacing.xSmall,
                            AppSpacing.medium,
                            AppSpacing.large,
                          ),
                          children: [
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppSpacing.medium,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      strings.contactDetails,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: AppSpacing.small),
                                    if (_savedAddress != null &&
                                        !_useNewAddress) ...[
                                      // العنوان المحفوظ الافتراضي، مقفول —
                                      // مفيش خانات مفتوحة.
                                      Container(
                                        padding: const EdgeInsets.all(
                                          AppSpacing.small,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.04,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: AppColors.primary.withValues(
                                              alpha: 0.45,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Icon(
                                              Icons.location_on_outlined,
                                              color: AppColors.primary,
                                              size: 22,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.xSmall,
                                            ),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _savedAddress!.fullName,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodyMedium
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                  if (_savedAddress!
                                                      .displayLine
                                                      .isNotEmpty)
                                                    Text(
                                                      _savedAddress!
                                                          .displayLine,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodyMedium
                                                          ?.copyWith(
                                                            color: AppColors
                                                                .secondaryText,
                                                          ),
                                                    ),
                                                  Text(
                                                    _savedAddress!.phone,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          color: AppColors
                                                              .secondaryText,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xSmall),
                                      OutlinedButton.icon(
                                        onPressed: _openNewAddressForm,
                                        icon: const Icon(
                                          Icons.add_location_alt_outlined,
                                        ),
                                        label: Text(
                                          strings.isArabic
                                              ? 'إضافة عنوان تاني'
                                              : 'Add another address',
                                        ),
                                      ),
                                    ] else ...[
                                      _buildField(
                                        label: strings.fullName,
                                        controller: _nameController,
                                        validator: (value) =>
                                            value == null ||
                                                value.trim().isEmpty
                                            ? strings.requiredField
                                            : null,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: AppSpacing.small),
                                      _buildField(
                                        label: strings.phoneNumber,
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        validator: _validatePhone,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: AppSpacing.small),
                                      _buildField(
                                        label: strings.address,
                                        controller: _addressController,
                                        validator: (value) =>
                                            value == null ||
                                                value.trim().isEmpty
                                            ? strings.requiredField
                                            : null,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      if (_savedAddress != null) ...[
                                        const SizedBox(
                                          height: AppSpacing.xSmall,
                                        ),
                                        TextButton.icon(
                                          onPressed: _useSavedAddress,
                                          icon: const Icon(
                                            Icons.location_on_outlined,
                                          ),
                                          label: Text(
                                            strings.isArabic
                                                ? 'استخدام العنوان المحفوظ'
                                                : 'Use saved address',
                                          ),
                                        ),
                                      ],
                                    ],
                                    const SizedBox(height: AppSpacing.small),
                                    _buildField(
                                      label: strings.notes,
                                      controller: _notesController,
                                      maxLines: 3,
                                      textInputAction: TextInputAction.done,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.small),
                            _OrderSummary(
                              lines: lines,
                              subtotal: subtotal,
                              shipping: shipping,
                              grandTotal: grandTotal,
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.medium),
                child: PrimaryButton(
                  label: strings.sendOrder,
                  icon: Icons.chat_outlined,
                  isLoading: _saving,
                  onPressed: _saving
                      ? null
                      : () => _submit(lines, subtotal, shipping, grandTotal),
                ),
              ),
            ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
    );
  }

  String? _validatePhone(String? value) {
    final strings = AppStrings.of(context);
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) return strings.invalidPhone;
    return null;
  }

  Future<void> _submit(
    List<CartLine> lines,
    int subtotal,
    int shipping,
    int grandTotal,
  ) async {
    // العنوان المحفوظ الافتراضي: الخانات مقفولة ومعبّاة منه أصلًا.
    if (_useNewAddress && !_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final now = DateTime.now().toUtc();
    final draft = OrderDraft(
      id: now.microsecondsSinceEpoch.toString(),
      createdAt: now,
      fullName: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      // الإجمالي النهائي شامل الشحن، زي الموقع.
      total: grandTotal,
      items: [
        for (final line in lines)
          OrderDraftItem(
            productId: line.product.id,
            quantity: line.quantity,
            unitPrice: line.unitPrice,
            variantId: line.variant?.id,
            variantLabel: line.variant?.labelFor(locale),
          ),
      ],
    );

    try {
      await ref.read(orderDraftRepositoryProvider).save(draft);
      // عنوان جديد من عميل مسجل: يتحفظ في عناوينه (افتراضي لو أول
      // عنوان) — best-effort ومش بيوقف الطلب أبدًا.
      if (_useNewAddress && AuthService.currentUser != null) {
        final phone = normalizeEgyptianPhone(draft.phoneNumber);
        if (phone != null) {
          unawaited(
            AuthService.addAddress(
              CustomerAddress(
                id: '',
                fullName: draft.fullName,
                phone: phone,
                addressLine1: draft.address,
                isDefault: _savedAddress == null,
              ),
            ).catchError((_) {}),
          );
        }
      }
      // Record-only into the store tables; failure never blocks WhatsApp.
      await recordOrderBestEffort(
        draft: draft,
        lines: lines,
        subtotal: subtotal,
        shipping: shipping,
        locale: locale.languageCode,
      );
      if (!mounted) return;
      final ar = strings.isArabic;
      String money(int amount) => moneyText(context, amount);
      final reference = 'OZT-APP-${draft.id}';
      final message = [
        ar
            ? 'طلب جديد من تطبيق One Zero Three'
            : 'New order from the One Zero Three app',
        '${ar ? 'رقم الطلب' : 'Order number'}: $reference',
        '',
        ar ? 'المنتجات:' : 'Items:',
        for (final line in lines)
          '- ${line.product.nameFor(locale)}'
              '${line.variant != null && line.variant!.hasMeaningfulLabel ? ' - ${line.variant!.labelFor(locale)}' : ''}'
              ' × ${line.quantity} '
              '(${money(line.unitPrice)} × ${line.quantity} = ${money(line.total)})',
        '',
        '${strings.subtotal}: ${money(subtotal)}',
        '${ar ? 'الشحن' : 'Shipping'}: '
            '${shipping == 0 ? (ar ? 'مجاني' : 'Free') : money(shipping)}',
        '${ar ? 'الإجمالي النهائي' : 'Grand total'}: ${money(grandTotal)}',
        '',
        '${strings.fullName}: ${draft.fullName}',
        '${strings.phoneNumber}: ${draft.phoneNumber}',
        '${strings.address}: ${draft.address}',
        if (draft.notes != null) '${strings.notes}: ${draft.notes}',
      ].join('\n');
      final receipt = OrderReceiptData(
        reference: reference,
        createdAt: draft.createdAt,
        fullName: draft.fullName,
        phoneNumber: draft.phoneNumber,
        address: draft.address,
        notes: draft.notes,
        items: [
          for (final line in lines)
            ReceiptItemData(
              name:
                  '${line.product.nameFor(locale)}'
                  '${line.variant != null && line.variant!.hasMeaningfulLabel ? ' - ${line.variant!.labelFor(locale)}' : ''}',
              quantity: line.quantity,
              price: line.unitPrice,
            ),
        ],
        subtotal: subtotal,
        shipping: shipping,
        total: grandTotal,
        whatsappMessage: message,
      );
      await ref.read(cartProvider.notifier).clear();
      if (!mounted) return;
      context.go('/order-success', extra: receipt);
    } on PlatformException {
      if (mounted) _showMessage(strings.errorTitle);
    } on StateError {
      if (mounted) _showMessage(strings.errorTitle);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({
    required this.lines,
    required this.subtotal,
    required this.shipping,
    required this.grandTotal,
  });

  final List<CartLine> lines;
  final int subtotal;
  final int shipping;
  final int grandTotal;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final remainingForFreeShipping = freeShippingThresholdEgp - subtotal;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.isArabic ? 'ملخص الطلب' : 'Order summary',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.small),
            for (final line in lines) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 52,
                    child: AppImage(
                      imageUrl: line.product.imageUrl,
                      aspectRatio: 1,
                      fit: BoxFit.contain,
                      icon: Icons.devices_other_outlined,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.small),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.product.nameFor(locale),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          '${moneyText(context, line.unitPrice)} × ${line.quantity}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xSmall),
                  Text(
                    moneyText(context, line.total),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            const Divider(height: AppSpacing.large),
            _SummaryRow(
              label: strings.subtotal,
              value: moneyText(context, subtotal),
            ),
            const SizedBox(height: AppSpacing.xSmall),
            _SummaryRow(
              label: strings.isArabic ? 'الشحن' : 'Shipping',
              value: shipping == 0
                  ? (strings.isArabic ? 'مجاني' : 'Free')
                  : moneyText(context, shipping),
              valueColor: shipping == 0 ? AppColors.primary : null,
            ),
            if (shipping > 0 && remainingForFreeShipping > 0) ...[
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                strings.isArabic
                    ? 'باقي ${moneyText(context, remainingForFreeShipping)} على الشحن المجاني'
                    : '${moneyText(context, remainingForFreeShipping)} away from free shipping',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.primaryHover,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const Divider(height: AppSpacing.large),
            _SummaryRow(
              label: strings.isArabic ? 'الإجمالي النهائي' : 'Grand total',
              value: moneyText(context, grandTotal),
              emphasized: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: style?.copyWith(
              color:
                  valueColor ??
                  (emphasized ? AppColors.primary : AppColors.primaryText),
              fontWeight: emphasized || valueColor != null
                  ? FontWeight.w700
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
