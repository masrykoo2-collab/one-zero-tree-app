import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/account/application/favorites_provider.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../features/cart/presentation/pages/cart_screen.dart'
    show moneyText;
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../features/products/domain/entities/product.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/responsive_content.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final favoriteIds = ref.watch(favoritesProvider);
    final products = ref
        .watch(productsProvider)
        .where((product) => favoriteIds.contains(product.id))
        .toList(growable: false);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: strings.favorites,
              showBack: true,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: products.isEmpty
                  ? EmptyState(
                      title: strings.noFavorites,
                      message: strings.isArabic
                          ? 'اضغط على قلب أي منتج عشان يظهر هنا.'
                          : 'Tap the heart on any product to see it here.',
                      icon: Icons.favorite_border,
                      actionLabel: strings.browseProducts,
                      onAction: () => context.go('/categories'),
                    )
                  : ResponsiveContent(
                      maxWidth: 960,
                      padding: EdgeInsets.zero,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount = constraints.maxWidth >= 900
                              ? 4
                              : constraints.maxWidth >= 620
                              ? 3
                              : 2;
                          final tileWidth =
                              (constraints.maxWidth -
                                  AppSpacing.medium * 2 -
                                  AppSpacing.small * (crossAxisCount - 1)) /
                              crossAxisCount;
                          // ارتفاع الصورة (نسبة 1.25) + باقي محتوى البطاقة.
                          final tileExtent =
                              (tileWidth - AppSpacing.small * 2) / 1.25 + 192;
                          return GridView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.medium,
                              AppSpacing.xSmall,
                              AppSpacing.medium,
                              AppSpacing.large,
                            ),
                            itemCount: products.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: AppSpacing.small,
                                  mainAxisSpacing: AppSpacing.small,
                                  mainAxisExtent: tileExtent,
                                ),
                            itemBuilder: (context, index) {
                              final product = products[index];
                              return _FavoriteProductCard(
                                product: product,
                                onTap: () =>
                                    context.push('/products/${product.id}'),
                                onAdd: () =>
                                    addProductToCart(context, ref, product),
                                onRemoveFavorite: () => ref
                                    .read(favoritesProvider.notifier)
                                    .toggle(product.id),
                              );
                            },
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteProductCard extends StatelessWidget {
  const _FavoriteProductCard({
    required this.product,
    required this.onTap,
    required this.onAdd,
    required this.onRemoveFavorite,
  });

  final Product product;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final VoidCallback onRemoveFavorite;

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
              Stack(
                children: [
                  AppImage(
                    imageUrl: product.imageUrl,
                    aspectRatio: 1.25,
                    fit: BoxFit.contain,
                    icon: Icons.devices_other_outlined,
                  ),
                  PositionedDirectional(
                    top: 2,
                    end: 2,
                    child: Material(
                      color: AppColors.card.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: strings.removeFavorite,
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 34,
                          height: 34,
                        ),
                        onPressed: onRemoveFavorite,
                        icon: const Icon(
                          Icons.favorite,
                          size: 18,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xSmall),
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
              const Spacer(),
              Text(
                moneyText(context, product.price),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xSmall / 2),
              Text(
                product.inStock ? strings.inStock : strings.outOfStock,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: product.inStock ? AppColors.primary : AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xSmall),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: product.inStock ? onAdd : null,
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: Text(
                    strings.addToCart,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
