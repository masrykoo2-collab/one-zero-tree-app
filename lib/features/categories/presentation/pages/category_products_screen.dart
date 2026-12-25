import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../features/products/domain/entities/product.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/brand_chip.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../../shared/widgets/responsive_content.dart';

/// Sort/filter options shown on the website category pages.
enum _CategorySort { all, bestSeller, under500, lowestPrice }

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
  _CategorySort _sort = _CategorySort.all;
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectSort(_CategorySort sort) {
    setState(() => _sort = sort);
    // Refresh to the first product whenever a filter/sort is chosen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
  }

  @override
  void didUpdateWidget(CategoryProductsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categoryId != widget.categoryId) {
      _selectedBrand = null;
      _sort = _CategorySort.all;
    }
  }

  List<Product> _applyFilters(List<Product> products, Locale locale) {
    var result = _selectedBrand == null
        ? List<Product>.of(products)
        : products
              .where((product) => product.brandFor(locale) == _selectedBrand)
              .toList();

    switch (_sort) {
      case _CategorySort.all:
        break;
      case _CategorySort.bestSeller:
        // Best sellers first, keeping catalog order within each group.
        final indexed = result.indexed.toList()
          ..sort((a, b) {
            if (a.$2.isBestSeller != b.$2.isBestSeller) {
              return a.$2.isBestSeller ? -1 : 1;
            }
            return a.$1.compareTo(b.$1);
          });
        result = indexed.map((entry) => entry.$2).toList();
      case _CategorySort.under500:
        result = result.where((product) => product.price < 500).toList();
      case _CategorySort.lowestPrice:
        result.sort((a, b) => a.price.compareTo(b.price));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(categoryProductsProvider(widget.categoryId));
    final category = categories.where((item) => item.id == widget.categoryId);

    if (category.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: EmptyState(
            title: strings.productUnavailable,
            message: strings.noResults,
            actionLabel: strings.browseProducts,
            onAction: () => context.go('/categories'),
          ),
        ),
      );
    }

    final brands =
        products
            .map((product) => product.brandFor(locale))
            .where((brand) => brand.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final filteredProducts = _applyFilters(products, locale);

    final sortOptions = <(_CategorySort, String)>[
      (_CategorySort.all, strings.sortAll),
      (_CategorySort.bestSeller, strings.sortBestSeller),
      (_CategorySort.under500, strings.sortUnder500),
      (_CategorySort.lowestPrice, strings.sortLowest),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: category.first.nameFor(locale),
              showBack: true,
              onBack: () => context.pop(),
              compact: true,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  strings.isArabic
                      ? '${filteredProducts.length} منتج'
                      : '${filteredProducts.length} products',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.secondaryText, fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            // البراندات فوق، وشريط الكل/الأكثر مبيعًا/تحت 500/الأقل
            // سعرًا تحتها (طلب أحمد 2026-12-24).
            if (brands.length > 1) ...[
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
              const SizedBox(height: AppSpacing.xSmall),
            ],
            SizedBox(
              height: 44,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                scrollDirection: Axis.horizontal,
                children: [
                  for (final option in sortOptions)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpacing.xSmall,
                      ),
                      child: BrandChip(
                        label: option.$2,
                        selected: _sort == option.$1,
                        onSelected: (_) => _selectSort(option.$1),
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
                      icon: Icons.filter_alt_off_outlined,
                      actionLabel: strings.isArabic
                          ? 'مسح الفلاتر'
                          : 'Clear filters',
                      onAction: () {
                        setState(() => _selectedBrand = null);
                        _selectSort(_CategorySort.all);
                      },
                    )
                  : ResponsiveContent(
                      maxWidth: 900,
                      padding: EdgeInsets.zero,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount = constraints.maxWidth >= 700
                              ? 3
                              : 2;
                          final tileWidth =
                              (constraints.maxWidth -
                                  AppSpacing.medium * 2 -
                                  AppSpacing.small * (crossAxisCount - 1)) /
                              crossAxisCount;
                          final itemExtent =
                              ((tileWidth - AppSpacing.small * 2) / 1.15) + 258;
                          return GridView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.medium,
                              0,
                              AppSpacing.medium,
                              AppSpacing.large,
                            ),
                            itemCount: filteredProducts.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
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
