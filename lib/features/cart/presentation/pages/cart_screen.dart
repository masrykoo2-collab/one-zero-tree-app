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
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/product_price.dart';
import '../../../../shared/widgets/responsive_content.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final lines = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);

    return Column(
      children: [
        AppHeader(title: strings.cart),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: DemoDataNotice(),
          ),
        ),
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
                padding: const EdgeInsets.all(AppSpacing.medium),
                children: [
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
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.medium),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SummaryRow(
                            label: strings.subtotal,
                            value: NumberFormat.decimalPattern(
                              Localizations.localeOf(context).toLanguageTag(),
                            ).format(total),
                          ),
                          const SizedBox(height: AppSpacing.small),
                          _SummaryRow(
                            label: strings.delivery,
                            value: strings.calculatedLater,
                          ),
                          const Divider(height: AppSpacing.large),
                          _SummaryRow(
                            label: strings.total,
                            value: NumberFormat.decimalPattern(
                              Localizations.localeOf(context).toLanguageTag(),
                            ).format(total),
                            emphasized: true,
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          PrimaryButton(
                            label: strings.checkout,
                            onPressed: () => context.push('/checkout'),
                          ),
                        ],
                      ),
                    ),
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
          .setQuantity(line.product.id, quantity);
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
      await ref.read(cartProvider.notifier).remove(line.product.id);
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.small),
        child: Row(
          children: [
            SizedBox(
              width: 84,
              child: InkWell(
                onTap: onOpen,
                borderRadius: AppRadii.buttonBorderRadius,
                child: Container(
                  height: 92,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppRadii.buttonBorderRadius,
                  ),
                  child: const Icon(
                    Icons.devices_other_outlined,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.product.brandFor(locale),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: AppColors.primary),
                  ),
                  Text(
                    line.product.nameFor(locale),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xSmall),
                  ProductPrice(amount: line.total),
                  const SizedBox(height: AppSpacing.xSmall),
                  Row(
                    children: [
                      _QuantityButton(
                        icon: Icons.remove,
                        onPressed: line.quantity > 1
                            ? () => onQuantityChanged(line.quantity - 1)
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.small,
                        ),
                        child: Text('${line.quantity}'),
                      ),
                      _QuantityButton(
                        icon: Icons.add,
                        onPressed: line.quantity < 99
                            ? () => onQuantityChanged(line.quantity + 1)
                            : null,
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: strings.remove,
                        visualDensity: VisualDensity.compact,
                        onPressed: onRemove,
                        icon: const Icon(Icons.delete_outline),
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

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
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
