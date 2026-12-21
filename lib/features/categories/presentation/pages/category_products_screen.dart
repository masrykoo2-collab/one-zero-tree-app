import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/brand_chip.dart';
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../../shared/widgets/responsive_content.dart';

class CategoryProductsScreen extends ConsumerStatefulWidget {
  const CategoryProductsScreen({required this.categoryId, super.key});

  final String categoryId;

  @override
  ConsumerState<CategoryProductsScreen> createState() =>
      _CategoryProductsScreenState();
}

class _CategoryProductsScreenState
    extends ConsumerState<CategoryProductsScreen> {
  String? _selectedBrand;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(categoryProductsProvider(widget.categoryId));
    final category = categories.where((item) => item.id == widget.categoryId);

    if (category.isEmpty) {
      return Scaffold(
        body: EmptyState(
          title: strings.productUnavailable,
          message: strings.noResults,
          actionLabel: strings.browseProducts,
          onAction: () => context.go('/categories'),
        ),
      );
    }

    final brands = products.map((product) => product.brandFor(locale)).toSet();
    final filteredProducts = _selectedBrand == null
        ? products
        : products
              .where((product) => product.brandFor(locale) == _selectedBrand)
              .toList(growable: false);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: category.first.nameFor(locale),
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
            const SizedBox(height: AppSpacing.small),
            SizedBox(
              height: 44,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                scrollDirection: Axis.horizontal,
                children: [
                  BrandChip(
                    label: strings.allBrands,
                    selected: _selectedBrand == null,
                    onSelected: (_) => setState(() => _selectedBrand = null),
                  ),
                  for (final brand in brands)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.xSmall,
                      ),
                      child: BrandChip(
                        label: brand,
                        selected: _selectedBrand == brand,
                        onSelected: (_) =>
                            setState(() => _selectedBrand = brand),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            Expanded(
              child: filteredProducts.isEmpty
                  ? EmptyState(
                      title: strings.noResults,
                      message: strings.tryAnotherSearch,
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
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.medium,
                            0,
                            AppSpacing.medium,
                            AppSpacing.large,
                          ),
                          itemCount: filteredProducts.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: AppSpacing.small,
                                mainAxisSpacing: AppSpacing.small,
                                mainAxisExtent: itemExtent,
                              ),
                          itemBuilder: (context, index) {
                            final product = filteredProducts[index];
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
