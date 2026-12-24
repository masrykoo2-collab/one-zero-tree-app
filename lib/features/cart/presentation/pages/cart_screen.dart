import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/application/cart_provider.dart';
import '../../../../features/cart/domain/entities/cart_line.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/responsive_content.dart';

/// أسعار الشحن RN Express حسب المحافظة/المنطقة في AppConfig،
/// وبتظهر في إتمام الطلب. مفيش شحن مجاني مهما كان الإجمالي.
String moneyText(BuildContext context, int amount) {
  final strings = AppStrings.of(context);
  final number = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  ).format(amount);
  return strings.isArabic ? '$number ج.م' : 'EGP $number';
}

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final lines = ref.watch(cartProvider);
    final subtotal = ref.watch(cartTotalProvider);

    return Column(
      children: [
        AppHeader(title: strings.cart),
        if (lines.isEmpty)
          Expanded(
            child: ResponsiveContent(
              maxWidth: 760,
              padding: EdgeInsets.zero,
              child: EmptyState(
                title: strings.emptyCartTitle,
                message: strings.emptyCartBody,
                icon: Icons.shopping_bag_outlined,
                actionLabel: strings.browseProducts,
                onAction: () => context.go('/home'),
              ),
            ),
          )
        else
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
                  const _ShippingBanner(),
                  const SizedBox(height: AppSpacing.small),
                  for (final line in lines) ...[
                    _CartLineCard(
                      line: line,
                      onQuantityChanged: (quantity) =>
                          _changeQuantity(context, ref, line, quantity),
                      onRemove: () => _remove(context, ref, line),
                      onOpen: () =>
                          context.push('/products/${line.product.id}'),
                    ),
                    const SizedBox(height: AppSpacing.small),
                  ],
                  _CartSummary(
                    subtotal: subtotal,
                    onCheckout: () => context.push('/checkout'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _changeQuantity(
    BuildContext context,
    WidgetRef ref,
    CartLine line,
    int quantity,
  ) async {
    try {
      await ref
          .read(cartProvider.notifier)
          .setQuantity(line.product.id, quantity, variantId: line.variant?.id);
    } on PlatformException {
      if (context.mounted) _showError(context);
    } on RangeError {
      if (context.mounted) _showError(context);
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    CartLine line,
  ) async {
    try {
      await ref
          .read(cartProvider.notifier)
          .remove(line.product.id, variantId: line.variant?.id);
    } on PlatformException {
      if (context.mounted) _showError(context);
    }
  }

  void _showError(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppStrings.of(context).errorTitle)));
  }
}

class _ShippingBanner extends StatelessWidget {
  const _ShippingBanner();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: AppRadii.cardBorderRadius,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.local_shipping_outlined,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.xSmall),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.isArabic
                      ? 'مصاريف الشحن حسب المحافظة والمنطقة'
                      : 'Shipping fee by governorate and area',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryHover,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xSmall / 2),
                Text(
                  strings.isArabic
                      ? 'هتظهر في إتمام الطلب عند اختيار المحافظة والمنطقة، مع مدة التسليم لو متاحة.'
                      : 'It will appear at checkout when you choose your governorate and area, with the delivery time when available.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.secondaryText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.subtotal, required this.onCheckout});

  final int subtotal;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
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
            _SummaryRow(
              label: strings.subtotal,
              value: moneyText(context, subtotal),
            ),
            const SizedBox(height: AppSpacing.xSmall),
            _SummaryRow(
              label: strings.isArabic ? 'الشحن' : 'Shipping',
              value: strings.isArabic
                  ? 'يُحسب في إتمام الطلب'
                  : 'Calculated at checkout',
            ),
            const Divider(height: AppSpacing.large),
            _SummaryRow(
              label: strings.isArabic
                  ? 'الإجمالي قبل الشحن'
                  : 'Total before shipping',
              value: moneyText(context, subtotal),
              emphasized: true,
            ),
            const SizedBox(height: AppSpacing.medium),
            PrimaryButton(label: strings.checkout, onPressed: onCheckout),
          ],
        ),
      ),
    );
  }
}

class _CartLineCard extends StatelessWidget {
  const _CartLineCard({
    required this.line,
    required this.onQuantityChanged,
    required this.onRemove,
    required this.onOpen,
  });

  final CartLine line;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onRemove;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final strings = AppStrings.of(context);
    final product = line.product;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.small),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 88,
              child: InkWell(
                onTap: onOpen,
                borderRadius: AppRadii.buttonBorderRadius,
                child: AppImage(
                  imageUrl: product.imageUrl,
                  aspectRatio: 0.92,
                  fit: BoxFit.contain,
                  icon: Icons.devices_other_outlined,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (product.brandFor(locale).trim().isNotEmpty)
                    Text(
                      product.brandFor(locale),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  Text(
                    product.nameFor(locale),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (line.variant != null &&
                      line.variant!.hasMeaningfulLabel) ...[
                    const SizedBox(height: AppSpacing.xSmall / 2),
                    Text(
                      line.variant!.labelFor(locale),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xSmall / 2),
                  Text(
                    strings.isArabic
                        ? 'سعر القطعة: ${moneyText(context, line.unitPrice)}'
                        : 'Unit price: ${moneyText(context, line.unitPrice)}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.secondaryText),
                  ),
                  if (!(line.variant?.inStock ?? product.inStock)) ...[
                    const SizedBox(height: AppSpacing.xSmall / 2),
                    Text(
                      strings.outOfStock,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xSmall),
                  Row(
                    children: [
                      _QuantityStepper(
                        quantity: line.quantity,
                        onChanged: onQuantityChanged,
                      ),
                      const SizedBox(width: AppSpacing.xSmall),
                      Expanded(
                        child: Text(
                          moneyText(context, line.total),
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: strings.remove,
                        visualDensity: VisualDensity.compact,
                        onPressed: onRemove,
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.quantity, required this.onChanged});

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadii.pillBorderRadius,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QuantityButton(
            icon: Icons.remove,
            onPressed: quantity > 1 ? () => onChanged(quantity - 1) : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 28),
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          _QuantityButton(
            icon: Icons.add,
            onPressed: quantity < 99 ? () => onChanged(quantity + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
              color: emphasized ? AppColors.primary : AppColors.primaryText,
              fontWeight: emphasized ? FontWeight.w700 : null,
            ),
          ),
        ),
      ],
    );
  }
}
