import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_radii.dart';
import '../../design_system/tokens/app_spacing.dart';
import '../../features/products/domain/entities/product.dart';
import 'app_image.dart';
import 'product_price.dart';
import 'stock_badge.dart';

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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.cardBorderRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.small),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppImage(
                imageUrl: product.imageUrl,
                aspectRatio: 1.3,
                icon: Icons.devices_other_outlined,
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                product.brandFor(locale),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(height: AppSpacing.xSmall / 2),
              Text(
                product.nameFor(locale),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xSmall),
              ProductPrice(amount: product.demoPrice),
              const SizedBox(height: AppSpacing.xSmall),
              StockBadge(inStock: product.inStock),
              const SizedBox(height: AppSpacing.xSmall),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: product.inStock ? onAdd : null,
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: Text(strings.addToCart, maxLines: 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
