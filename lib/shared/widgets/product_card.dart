import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/components/glass_surface.dart';
import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_radii.dart';
import '../../design_system/tokens/app_spacing.dart';
import '../../features/products/domain/entities/product.dart';
import 'app_image.dart';
import 'flow_button.dart';
import 'product_price.dart';
import 'stock_badge.dart';

/// Product card matching the One Zero Three website: glass rounded card,
/// real product image, brand, name, price, stock and an add-to-cart button.
class ProductCard extends StatelessWidget {
  const ProductCard({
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
    final textTheme = Theme.of(context).textTheme;

    // Glass material, no BackdropFilter: product cards repeat in long
    // lists, so translucency + shiny edge + soft shadow carry the look.
    return Container(
      decoration: glassDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.cardBorderRadius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.small),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    AppImage(
                      imageUrl: product.imageUrl,
                      aspectRatio: 1.15,
                      fit: BoxFit.contain,
                      icon: Icons.devices_other_outlined,
                    ),
                    if (!product.inStock)
                      PositionedDirectional(
                        top: AppSpacing.xSmall,
                        start: AppSpacing.xSmall,
                        child: StockBadge(inStock: product.inStock),
                      ),
                    if (product.isBestSeller || product.isNew)
                      PositionedDirectional(
                        top: AppSpacing.xSmall,
                        end: AppSpacing.xSmall,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.small,
                            vertical: AppSpacing.xSmall / 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: AppRadii.pillBorderRadius,
                          ),
                          child: Text(
                            product.isBestSeller
                                ? strings.sortBestSeller
                                : (strings.isArabic ? 'جديد' : 'New'),
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.onPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xSmall),
                Text(
                  product.brandFor(locale),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xSmall / 2),
                SizedBox(
                  height: 42,
                  child: Text(
                    product.nameFor(locale),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(height: 1.35),
                  ),
                ),
                const SizedBox(height: AppSpacing.xSmall),
                ProductPrice(amount: product.price, emphasized: true),
                if (product.inStock) ...[
                  const SizedBox(height: AppSpacing.xSmall),
                  StockBadge(inStock: product.inStock),
                ],
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FlowButton(
                    label: product.inStock
                        ? strings.addToCart
                        : strings.outOfStock,
                    icon: Icons.add_shopping_cart_outlined,
                    height: 44,
                    onPressed: product.inStock ? onAdd : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
