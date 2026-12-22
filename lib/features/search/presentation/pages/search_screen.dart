import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../features/products/domain/entities/product.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_search_bar.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/product_price.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../../../../shared/widgets/stock_badge.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() => _query = value);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final allProducts = ref.watch(productsProvider);
    final products = _search(allProducts, _query);
    final suggestions = strings.isArabic
        ? const [
            (Icons.speaker_outlined, 'سبيكر'),
            (Icons.earbuds_outlined, 'ايربودز'),
            (Icons.bolt_outlined, 'شاحن'),
            (Icons.watch_outlined, 'ساعة ذكية'),
          ]
        : const [
            (Icons.speaker_outlined, 'Speaker'),
            (Icons.earbuds_outlined, 'Earbuds'),
            (Icons.bolt_outlined, 'Charger'),
            (Icons.watch_outlined, 'Smart watch'),
          ];
    final hasQuery = _query.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: ResponsiveContent(
          maxWidth: 760,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AppHeader(
                title: strings.search,
                showBack: true,
                onBack: () => context.pop(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: AppSearchBar(
                  controller: _controller,
                  autofocus: true,
                  onChanged: (value) => setState(() => _query = value),
                  onSubmitted: (value) => setState(() => _query = value),
                ),
              ),
              if (!hasQuery) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.medium,
                    AppSpacing.large,
                    AppSpacing.medium,
                    AppSpacing.small,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      strings.searchPopular,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: AppSpacing.small,
                      runSpacing: AppSpacing.small,
                      children: [
                        for (final suggestion in suggestions)
                          ActionChip(
                            avatar: Icon(
                              suggestion.$1,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            label: Text(suggestion.$2),
                            backgroundColor: AppColors.card,
                            side: const BorderSide(color: AppColors.cardBorder),
                            shape: const StadiumBorder(),
                            onPressed: () => _setQuery(suggestion.$2),
                          ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
              ] else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.medium,
                    AppSpacing.medium,
                    AppSpacing.medium,
                    AppSpacing.small,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${strings.searchResults} (${products.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _setQuery(''),
                        icon: const Icon(Icons.close, size: 18),
                        label: Text(strings.isArabic ? 'مسح' : 'Clear'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: products.isEmpty
                      ? EmptyState(
                          title: strings.noResults,
                          message: strings.tryAnotherSearch,
                          icon: Icons.search_off,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.medium,
                            0,
                            AppSpacing.medium,
                            AppSpacing.large,
                          ),
                          itemCount: products.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpacing.small),
                          itemBuilder: (context, index) => _SearchResultRow(
                            product: products[index],
                            onTap: () =>
                                context.push('/products/${products[index].id}'),
                            onAdd: () =>
                                addProductToCart(context, ref, products[index]),
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Local search over the real catalog (name, brand and description in both
  /// languages), tolerant of common Arabic spelling variants. Name matches
  /// rank before brand matches, which rank before description matches.
  List<Product> _search(List<Product> products, String query) {
    final normalizedQuery = _normalize(query);
    if (normalizedQuery.isEmpty) return const [];
    final tokens = normalizedQuery
        .split(' ')
        .where((token) => token.isNotEmpty)
        .toList(growable: false);

    final ranked = <(int, int, Product)>[];
    for (var index = 0; index < products.length; index++) {
      final product = products[index];
      final name = _normalize('${product.nameAr} ${product.nameEn}');
      final brand = _normalize('${product.brandAr} ${product.brandEn}');
      final description = _normalize(
        '${product.descriptionAr} ${product.descriptionEn}',
      );
      final haystack = '$name $brand $description';
      if (!tokens.every(haystack.contains)) continue;

      final rank = name.contains(normalizedQuery)
          ? 0
          : brand.contains(normalizedQuery)
          ? 1
          : name.contains(tokens.first)
          ? 2
          : 3;
      ranked.add((rank, index, product));
    }
    ranked.sort((a, b) {
      final byRank = a.$1.compareTo(b.$1);
      return byRank != 0 ? byRank : a.$2.compareTo(b.$2);
    });
    return ranked.map((entry) => entry.$3).toList(growable: false);
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '')
        .replaceAll(RegExp('[إأآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .trim();
  }
}

class _SearchResultRow extends StatelessWidget {
  const _SearchResultRow({
    required this.product,
    required this.onTap,
    required this.onAdd,
  });

  final Product product;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.cardBorderRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.small),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 84,
                child: AppImage(
                  imageUrl: product.imageUrl,
                  aspectRatio: 1,
                  fit: BoxFit.contain,
                  icon: Icons.devices_other_outlined,
                ),
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.brandFor(locale),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xSmall / 2),
                    Text(
                      product.nameFor(locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xSmall),
                    Row(
                      children: [
                        ProductPrice(amount: product.price),
                        const SizedBox(width: AppSpacing.small),
                        StockBadge(inStock: product.inStock),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xSmall),
              IconButton.filled(
                tooltip: AppStrings.of(context).addToCart,
                onPressed: product.inStock ? onAdd : null,
                icon: const Icon(Icons.add_shopping_cart_outlined, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.buttonBorderRadius,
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
