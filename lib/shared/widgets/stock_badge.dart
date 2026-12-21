import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_radii.dart';
import '../../design_system/tokens/app_spacing.dart';

class StockBadge extends StatelessWidget {
  const StockBadge({required this.inStock, super.key});

  final bool inStock;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.small,
        vertical: AppSpacing.xSmall / 2,
      ),
      decoration: BoxDecoration(
        color: inStock
            ? AppColors.primary.withValues(alpha: 0.08)
            : AppColors.background,
        borderRadius: AppRadii.pillBorderRadius,
      ),
      child: Text(
        inStock ? strings.inStock : strings.outOfStock,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: inStock ? AppColors.primary : AppColors.secondaryText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
