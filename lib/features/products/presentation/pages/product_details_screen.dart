import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/account/application/favorites_provider.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/product_price.dart';
import '../../../../shared/widgets/stock_badge.dart';
import '../../application/catalog_providers.dart';
import '../../domain/entities/product.dart';

class ProductDetailsScreen extends ConsumerStatefulWidget {
  const ProductDetailsScreen({required this.productId, super.key});

  final String productId;

  @override
  ConsumerState<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final product = ref.watch(productProvider(widget.productId));
    if (product == null) {
      return Scaffold(
        body: EmptyState(
          title: strings.productUnavailable,
          message: strings.noResults,
          actionLabel: strings.browseProducts,
          onAction: () => context.go('/categories'),
        ),
      );
    }

    final imageUrls = product.galleryUrls.isEmpty
        ? <String?>[product.imageUrl]
        : product.galleryUrls;
    final isFavorite = ref.watch(favoritesProvider).contains(product.id);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: AppHeader(
                title: strings.details,
                showBack: true,
                onBack: () => context.pop(),
                actions: [
                  IconButton(
                    tooltip: isFavorite
                        ? strings.removeFavorite
                        : strings.favorite,
                    onPressed: () =>
                        ref.read(favoritesProvider.notifier).toggle(product.id),
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            key: ValueKey(isFavorite),
                            color: isFavorite ? AppColors.primary : null,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
              ),
              sliver: SliverList.list(
                children: [
                  const DemoDataNotice(),
                  const SizedBox(height: AppSpacing.medium),
                  _ProductGallery(imageUrls: imageUrls),
                  const SizedBox(height: AppSpacing.large),
                  Text(
                    product.brandFor(locale),
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: AppColors.primary),
                  ),
                  const SizedBox(height: AppSpacing.xSmall),
                  Text(
                    product.nameFor(locale),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  StockBadge(inStock: product.inStock),
                  const SizedBox(height: AppSpacing.medium),
                  ProductPrice(amount: product.demoPrice, emphasized: true),
                  const SizedBox(height: AppSpacing.large),
                  Text(
                    strings.description,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xSmall),
                  Text(
                    product.descriptionFor(locale),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: AppSpacing.large),
                  Text(
                    strings.specifications,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  _SpecificationsCard(product: product),
                  if (_validYoutubeUrl(product.videoReviewUrl)) ...[
                    const SizedBox(height: AppSpacing.large),
                    _VideoReviewButton(url: product.videoReviewUrl!),
                  ],
                  const SizedBox(height: AppSpacing.large),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.medium),
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(top: BorderSide(color: AppColors.cardBorder)),
          ),
          child: Row(
            children: [
              _QuantitySelector(
                quantity: _quantity,
                onChanged: (value) => setState(() => _quantity = value),
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: FilledButton.icon(
                  onPressed: product.inStock
                      ? () => addProductToCart(
                          context,
                          ref,
                          product,
                          quantity: _quantity,
                        )
                      : null,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(strings.addToCart, maxLines: 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _validYoutubeUrl(String? value) {
    final uri = Uri.tryParse(value ?? '');
    return uri != null &&
        uri.scheme == 'https' &&
        (uri.host == 'youtube.com' ||
            uri.host.endsWith('.youtube.com') ||
            uri.host == 'youtu.be');
  }
}

class _ProductGallery extends StatefulWidget {
  const _ProductGallery({required this.imageUrls});

  final List<String?> imageUrls;

  @override
  State<_ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<_ProductGallery> {
  late final PageController _controller;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 280,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.imageUrls.length,
            onPageChanged: (index) => setState(() => _selectedIndex = index),
            itemBuilder: (context, index) => Center(
              child: AppImage(
                imageUrl: widget.imageUrls[index],
                aspectRatio: 1,
                icon: Icons.devices_other_outlined,
              ),
            ),
          ),
        ),
        if (widget.imageUrls.length > 1) ...[
          const SizedBox(height: AppSpacing.small),
          SizedBox(
            height: 70,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.imageUrls.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.small),
              itemBuilder: (context, index) => InkWell(
                onTap: () {
                  _controller.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                  );
                },
                borderRadius: AppRadii.buttonBorderRadius,
                child: Container(
                  width: 70,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _selectedIndex == index
                          ? AppColors.primary
                          : AppColors.cardBorder,
                    ),
                    borderRadius: AppRadii.buttonBorderRadius,
                  ),
                  child: ClipRRect(
                    borderRadius: AppRadii.buttonBorderRadius,
                    child: AppImage(
                      imageUrl: widget.imageUrls[index],
                      aspectRatio: 1,
                      icon: Icons.image_outlined,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _QuantitySelector extends StatelessWidget {
  const _QuantitySelector({required this.quantity, required this.onChanged});

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: AppRadii.buttonBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: quantity > 1 ? () => onChanged(quantity - 1) : null,
            icon: const Icon(Icons.remove, size: 18),
          ),
          Text('$quantity', style: Theme.of(context).textTheme.titleMedium),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: quantity < 99 ? () => onChanged(quantity + 1) : null,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      ),
    );
  }
}

class _SpecificationsCard extends StatelessWidget {
  const _SpecificationsCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Card(
      child: Column(
        children: [
          for (var index = 0; index < product.specifications.length; index++)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.medium),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      product.specifications[index].labelFor(locale),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.secondaryText),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      product.specifications[index].valueFor(locale),
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _VideoReviewButton extends StatelessWidget {
  const _VideoReviewButton({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return OutlinedButton.icon(
      onPressed: () async {
        try {
          final launched = await launchUrl(
            Uri.parse(url),
            mode: LaunchMode.externalApplication,
          );
          if (!launched && context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(strings.errorTitle)));
          }
        } on PlatformException {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(strings.errorTitle)));
        }
      },
      icon: const Icon(Icons.play_circle_outline),
      label: Text(strings.videoReview),
    );
  }
}
