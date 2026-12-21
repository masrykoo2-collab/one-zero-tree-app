import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/account/application/favorites_provider.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/product_card.dart';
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
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.medium),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DemoDataNotice(),
              ),
            ),
            Expanded(
              child: products.isEmpty
                  ? EmptyState(
                      title: strings.noFavorites,
                      message: strings.emptyCartBody,
                      icon: Icons.favorite_border,
                      actionLabel: strings.browseProducts,
                      onAction: () => context.go('/categories'),
                    )
                  : ResponsiveContent(
                      maxWidth: 760,
                      padding: EdgeInsets.zero,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                        final tileWidth =
                            (constraints.maxWidth -
                                (AppSpacing.medium * 2) -
                                AppSpacing.small) /
                            2;
                        final itemExtent =
                            ((tileWidth - AppSpacing.small * 2) / 1.15) + 258;
                        return GridView.builder(
                          padding: const EdgeInsets.all(AppSpacing.medium),
                          itemCount: products.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: AppSpacing.small,
                                mainAxisSpacing: AppSpacing.small,
                                mainAxisExtent: itemExtent,
                              ),
                          itemBuilder: (context, index) {
                            final product = products[index];
                            return ProductCard(
                              product: product,
                              onTap: () =>
                                  context.push('/products/${product.id}'),
                              onAdd: () =>
                                  addProductToCart(context, ref, product),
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
