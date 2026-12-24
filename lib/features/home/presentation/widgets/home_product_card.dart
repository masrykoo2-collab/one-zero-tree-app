import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/components/glass_surface.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/products/domain/entities/product.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_pressable.dart';
import '../../../../shared/widgets/product_price.dart';
import '../../../../shared/widgets/stock_badge.dart';

class HomeProductCard extends StatelessWidget {
  const HomeProductCard({
    required this.product,
    required this.onTap,
    required this.onAdd,
    super.key,
  });

  final Product product;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final strings = AppStrings.of(context);

    return AppPressable(
      key: ValueKey<String>('home-product-${product.id}'),
      onPressed: onTap,
      semanticLabel: product.nameFor(locale),
      borderRadius: AppRadii.cardBorderRadius,
      // Glass material without blur (cards repeat in scrolling rows).
      child: Container(
        decoration: glassDecoration(),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.small),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppImage(
                imageUrl: product.imageUrl,
                aspectRatio: 1.2,
                fit: BoxFit.contain,
                icon: _categoryIcon(product.categoryId),
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                product.brandFor(locale),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                product.nameFor(locale),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xSmall),
              ProductPrice(amount: product.price, emphasized: true),
              const SizedBox(height: AppSpacing.xSmall),
              Row(
                children: [
                  Expanded(child: StockBadge(inStock: product.inStock)),
                  const SizedBox(width: AppSpacing.xSmall),
                  AppPressable(
                    key: ValueKey<String>('home-add-${product.id}'),
                    enabled: product.inStock,
                    onPressed: product.inStock ? onAdd : null,
                    semanticLabel: strings.addToCart,
                    borderRadius: AppRadii.buttonBorderRadius,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.small,
                      ),
                      decoration: BoxDecoration(
                        color: product.inStock
                            ? AppColors.primary
                            : AppColors.background,
                        borderRadius: AppRadii.buttonBorderRadius,
                        border: product.inStock
                            ? null
                            : Border.all(color: AppColors.cardBorder),
                      ),
                      child: Icon(
                        Icons.add_shopping_cart_outlined,
                        color: product.inStock
                            ? AppColors.onPrimary
                            : AppColors.secondaryText,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon(String categoryId) => switch (categoryId) {
    'audio' => Icons.mic_none_rounded,
    'creator' => Icons.video_camera_back_outlined,
    'lighting' => Icons.light_mode_outlined,
    'charging' => Icons.bolt_outlined,
    'mobile' => Icons.devices_other_outlined,
    'storage' => Icons.storage_outlined,
    _ => Icons.devices_other_outlined,
  };
}
