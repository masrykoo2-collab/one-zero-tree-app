import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/whatsapp_service.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/account/application/favorites_provider.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../../shared/widgets/product_price.dart';
import '../../../../shared/widgets/responsive_content.dart';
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
  void didUpdateWidget(ProductDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId) {
      _quantity = 1;
    }
  }

  Future<void> _askOnWhatsApp(Product product) async {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    if (!WhatsAppService.isConfigured) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.whatsappNotConfigured)));
      return;
    }
    final message = strings.isArabic
        ? 'مرحبًا، أستفسر عن منتج: ${product.nameFor(locale)} '
              '(${product.price} ${strings.price})'
        : 'Hello, I have a question about: ${product.nameFor(locale)} '
              '(${product.price} ${strings.price})';
    try {
      await WhatsAppService.open(message: message);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.errorTitle)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final product = ref.watch(productProvider(widget.productId));
    if (product == null) {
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

    final imageUrls = <String?>[
      if (product.imageUrl != null && product.imageUrl!.trim().isNotEmpty)
        product.imageUrl,
      ...product.galleryUrls.where(
        (url) => url.trim().isNotEmpty && url != product.imageUrl,
      ),
    ];
    final isFavorite = ref.watch(favoritesProvider).contains(product.id);
    final similarProducts = ref
        .watch(categoryProductsProvider(product.categoryId))
        .where((item) => item.id != product.id)
        .take(10)
        .toList(growable: false);
    final description = product.descriptionFor(locale).trim();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppHeader(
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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.large),
                child: ResponsiveContent(
                  maxWidth: 760,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ProductGallery(
                        key: ValueKey(product.id),
                        imageUrls: imageUrls,
                      ),
                      const SizedBox(height: AppSpacing.large),
                      Text(
                        product.brandFor(locale),
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xSmall),
                      Text(
                        product.nameFor(locale),
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.medium),
                          child: Row(
                            children: [
                              Expanded(
                                child: ProductPrice(
                                  amount: product.price,
                                  emphasized: true,
                                ),
                              ),
                              StockBadge(inStock: product.inStock),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.small),
                      OutlinedButton.icon(
                        onPressed: () => _askOnWhatsApp(product),
                        icon: const Icon(Icons.chat_bubble_outline, size: 20),
                        label: Text(strings.askWhatsapp),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadii.buttonBorderRadius,
                          ),
                        ),
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.large),
                        Text(strings.description, style: textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xSmall),
                        Text(
                          description,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.secondaryText,
                            height: 1.6,
                          ),
                        ),
                      ],
                      if (product.specifications.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.large),
                        Text(
                          strings.specifications,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.small),
                        _SpecificationsCard(product: product),
                      ],
                      if (_validYoutubeUrl(product.videoReviewUrl)) ...[
                        const SizedBox(height: AppSpacing.large),
                        _VideoReviewButton(url: product.videoReviewUrl!),
                      ],
                      if (similarProducts.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.large),
                        Text(
                          strings.similarProducts,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.small),
                        SizedBox(
                          height: 374,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: similarProducts.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: AppSpacing.small),
                            itemBuilder: (context, index) {
                              final similar = similarProducts[index];
                              return SizedBox(
                                width: 168,
                                child: ProductCard(
                                  product: similar,
                                  onTap: () =>
                                      context.push('/products/${similar.id}'),
                                  onAdd: () =>
                                      addProductToCart(context, ref, similar),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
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
          child: ResponsiveContent(
            maxWidth: 760,
            padding: EdgeInsets.zero,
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
                    icon: const Icon(Icons.add_shopping_cart_outlined),
                    label: Text(
                      product.inStock ? strings.addToCart : strings.outOfStock,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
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
  const _ProductGallery({required this.imageUrls, super.key});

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
    final urls = widget.imageUrls.isEmpty
        ? const <String?>[null]
        : widget.imageUrls;

    return Column(
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              SizedBox(
                height: 320,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: urls.length,
                  onPageChanged: (index) =>
                      setState(() => _selectedIndex = index),
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.all(AppSpacing.small),
                    child: AppImage(
                      imageUrl: urls[index],
                      aspectRatio: 1,
                      fit: BoxFit.contain,
                      icon: Icons.devices_other_outlined,
                    ),
                  ),
                ),
              ),
              if (urls.length > 1)
                PositionedDirectional(
                  end: AppSpacing.small,
                  bottom: AppSpacing.small,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.small,
                      vertical: AppSpacing.xSmall / 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: AppRadii.pillBorderRadius,
                    ),
                    child: Text(
                      '${_selectedIndex + 1} / ${urls.length}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (urls.length > 1) ...[
          const SizedBox(height: AppSpacing.small),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: urls.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.small),
              itemBuilder: (context, index) {
                final selected = _selectedIndex == index;
                return InkWell(
                  onTap: () {
                    _controller.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                    );
                  },
                  borderRadius: AppRadii.buttonBorderRadius,
                  child: Container(
                    width: 72,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : AppColors.cardBorder,
                        width: selected ? 2 : 1,
                      ),
                      borderRadius: AppRadii.buttonBorderRadius,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: AppImage(
                        imageUrl: urls[index],
                        aspectRatio: 1,
                        fit: BoxFit.contain,
                        icon: Icons.image_outlined,
                      ),
                    ),
                  ),
                );
              },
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
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < product.specifications.length; index++)
            Column(
              children: [
                if (index > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                    vertical: AppSpacing.small,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.specifications[index].labelFor(locale),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.secondaryText),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.small),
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
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.buttonBorderRadius,
        ),
      ),
    );
  }
}
