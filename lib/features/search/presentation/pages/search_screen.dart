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
import '../../../../shared/widgets/demo_data_notice.dart';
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

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final repository = ref.watch(catalogRepositoryProvider);
    final products = repository.search(_query);
    final suggestions = [
      strings.searchTermMic,
      strings.searchTermAudio,
      strings.searchTermTripod,
      strings.searchTermLight,
    ];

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
              child: Column(
                children: [
                  AppSearchBar(
                    controller: _controller,
                    autofocus: true,
                    onChanged: (value) => setState(() => _query = value),
                    onSubmitted: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DemoDataNotice(),
                  ),
                ],
              ),
            ),
            if (_query.trim().isEmpty) ...[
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
                          label: Text(suggestion),
                          onPressed: () {
                            _controller.text = suggestion;
                            setState(() => _query = suggestion);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.all(AppSpacing.medium),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    strings.searchResults,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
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
            if (_query.trim().isEmpty) const Spacer(),
          ],
        ),
        ),
      ),
    );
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
            children: [
              SizedBox(
                width: 82,
                child: AppImage(
                  imageUrl: product.imageUrl,
                  aspectRatio: 1,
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
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: AppColors.primary),
                    ),
                    const SizedBox(height: AppSpacing.xSmall / 2),
                    Text(
                      product.nameFor(locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.small),
                    ProductPrice(amount: product.demoPrice),
                    const SizedBox(height: AppSpacing.small),
                    StockBadge(inStock: product.inStock),
                  ],
                ),
              ),
              IconButton(
                tooltip: AppStrings.of(context).addToCart,
                onPressed: product.inStock ? onAdd : null,
                icon: const Icon(Icons.add_shopping_cart),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
