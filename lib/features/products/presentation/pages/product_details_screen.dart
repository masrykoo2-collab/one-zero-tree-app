import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
import '../../../../shared/widgets/flow_button.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../../shared/widgets/product_price.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../../../../shared/widgets/stock_badge.dart';
import '../../application/catalog_providers.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_content.dart';

class ProductDetailsScreen extends ConsumerStatefulWidget {
  const ProductDetailsScreen({required this.productId, super.key});

  final String productId;

  @override
  ConsumerState<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  int _quantity = 1;

  /// المتغير المختار (مقاس/لون)؛ null يعني لسه ما اتهيأش للمنتج ده.
  String? _selectedVariantId;

  @override
  void didUpdateWidget(ProductDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId) {
      _quantity = 1;
      _selectedVariantId = null;
    }
  }

  ProductVariant? _selectedVariant(Product product) {
    final selectable = product.selectableVariants;
    if (selectable.isEmpty) return null;
    for (final variant in selectable) {
      if (variant.id == _selectedVariantId) return variant;
    }
    // الافتراضي: أول متغير متاح، وإلا الأول.
    for (final variant in selectable) {
      if (variant.inStock) return variant;
    }
    return selectable.first;
  }

  Future<void> _askOnWhatsApp(Product product) async {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context);
    final variant = _selectedVariant(product);
    final variantSuffix = variant == null
        ? ''
        : ' - ${variant.labelFor(locale)}';
    final price = variant?.price ?? product.price;
    if (!WhatsAppService.isConfigured) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.whatsappNotConfigured)));
      return;
    }
    final message = strings.isArabic
        ? 'مرحبًا، أستفسر عن منتج: ${product.nameFor(locale)}$variantSuffix '
              '($price ${strings.price})'
        : 'Hello, I have a question about: ${product.nameFor(locale)}$variantSuffix '
              '($price ${strings.price})';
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
    final isUsedIphone = product.id.startsWith('used-');
    final rawDescription = product.descriptionFor(locale);
    final description =
        (isUsedIphone
                ? rawDescription
                      .replaceAll('جهاز واحد فقط.', '')
                      .replaceAll('جهاز واحد فقط', '')
                : rawDescription)
            .trim();
    final textTheme = Theme.of(context).textTheme;
    final descriptionBlocks = ref.watch(
      productDescriptionBlocksProvider(product.id),
    );
    // كل منتج ظاهر له مميزات ومواصفات بتصميم: الافتراضي من وصف
    // المنتج الحقيقي ومواصفاته وصوره (من غير اختراع)، ومحتوى
    // الداشبورد (sort 1/2) يغطي الافتراضي حقل بحقل.
    final fIdx = description.indexOf(
      RegExp(r'أهم المميزات|المميزات والمواصفات'),
    );
    final sIdx = description.indexOf('المواصفات', fIdx < 0 ? 0 : fIdx);
    final basicDescription =
        (fIdx > 0 ? description.substring(0, fIdx) : description).trim();
    String clean(String t) => t
        .replaceFirst(RegExp(r'^.*?المميزات( والمواصفات)?\s*:?\s*'), '')
        .replaceFirst(RegExp(r'^المواصفات\s*:?\s*'), '')
        .trim();
    final parsedFeatures = fIdx >= 0
        ? clean(description.substring(fIdx, sIdx > fIdx ? sIdx : null))
        : '';
    final parsedSpecs = sIdx >= 0 ? clean(description.substring(sIdx)) : '';
    final specText = product.specifications
        .map((e) => '${e.labelFor(locale)}: ${e.valueFor(locale)}')
        .join('\n');
    String imgAt(int i) =>
        imageUrls.isEmpty ? '' : imageUrls[i.clamp(0, imageUrls.length - 1)]!;
    ProductDescriptionBlock merged(int sort, String text, String image) {
      ProductDescriptionBlock? dash;
      for (final b in descriptionBlocks) {
        if (b.sortOrder == sort) dash = b;
      }
      final dashText = dash?.bodyFor(locale) ?? '';
      return ProductDescriptionBlock(
        sortOrder: sort,
        bodyAr: dashText.isNotEmpty ? dashText : text,
        bodyEn: dashText.isNotEmpty ? dashText : text,
        imageUrl: (dash?.hasImage ?? false) ? dash!.imageUrl : image,
      );
    }

    final featuresBlock = merged(
      1,
      parsedFeatures.isNotEmpty ? parsedFeatures : basicDescription,
      imgAt(1),
    );
    // بلوك الاستخدامات (sort_order=3) من الداشبورد بس، من غير
    // افتراضي مخترع: لو مش موجود في قاعدة البيانات ما يظهرش.
    ProductDescriptionBlock? usesBlock;
    for (final b in descriptionBlocks) {
      if (b.sortOrder == 3 && !b.isEmpty) usesBlock = b;
    }
    final specificationsBlock = merged(
      2,
      parsedSpecs.isNotEmpty
          ? parsedSpecs
          : (specText.isNotEmpty ? specText : product.nameFor(locale)),
      imgAt(2),
    );
    final selectableVariants = product.selectableVariants;
    final selectedVariant = _selectedVariant(product);
    final displayPrice = selectedVariant?.price ?? product.price;
    final displayInStock = selectedVariant?.inStock ?? product.inStock;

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
                        isUsedIphone
                            ? product
                                  .nameFor(locale)
                                  .replaceAll(RegExp(r'\s+\d+\s*GB.*$'), '')
                                  .trim()
                            : product.nameFor(locale),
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
                                  amount: displayPrice,
                                  emphasized: true,
                                ),
                              ),
                              if (isUsedIphone)
                                _UsedIphoneBadges(product: product),
                              const SizedBox(width: AppSpacing.xSmall),
                              if (displayInStock) StockBadge(inStock: true),
                            ],
                          ),
                        ),
                      ),
                      if (!displayInStock) ...[
                        const SizedBox(height: AppSpacing.small),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: StockBadge(inStock: false),
                        ),
                      ],
                      if (isUsedIphone) ...[
                        const SizedBox(height: AppSpacing.medium),
                        _UsedIphoneSummary(product: product),
                      ] else if (selectableVariants.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.medium),
                        Text(
                          strings.isArabic
                              ? 'اختار المقاس / اللون'
                              : 'Choose size / color',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xSmall),
                        Wrap(
                          spacing: AppSpacing.xSmall,
                          runSpacing: AppSpacing.xSmall,
                          children: [
                            for (final variant in selectableVariants)
                              _VariantChip(
                                variant: variant,
                                locale: locale,
                                selected: variant.id == selectedVariant?.id,
                                onSelected: variant.inStock
                                    ? () => setState(
                                        () => _selectedVariantId = variant.id,
                                      )
                                    : null,
                              ),
                          ],
                        ),
                      ],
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
                      if (basicDescription.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.large),
                        Text(strings.description, style: textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xSmall),
                        Text(
                          basicDescription,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.secondaryText,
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
                      const SizedBox(height: AppSpacing.large),
                      _VideoReviewBanner(product: product),
                      // تحت كفر/فيديو الشرح: «المميزات» (sort_order=1)
                      // وبعدها «المواصفات» (sort_order=2) من الداشبورد،
                      // كل بلوك بعنوانه ونصه وصورته. الفاضي بيختفي
                      // تمامًا من غير أي placeholder.
                      _DescriptionBlock(
                        block: featuresBlock,
                        title: strings.isArabic ? 'المميزات' : 'Features',
                      ),
                      _DescriptionBlock(
                        block: specificationsBlock,
                        title: strings.specifications,
                      ),
                      if (usesBlock != null)
                        _DescriptionBlock(
                          block: usesBlock,
                          title: strings.isArabic ? 'الاستخدامات' : 'Uses',
                        ),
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
          decoration: BoxDecoration(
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
                  child: FlowButton(
                    label: displayInStock
                        ? strings.addToCart
                        : strings.outOfStock,
                    icon: Icons.add_shopping_cart_outlined,
                    onPressed: displayInStock
                        ? () => addProductToCart(
                            context,
                            ref,
                            product,
                            quantity: _quantity,
                            variant: selectedVariant,
                          )
                        : null,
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

/// ملخص جهاز الآيفون المستعمل مكان اختيار المقاس/اللون:
/// المساحة، نسبة البطارية، ومعاه علبة ولا لأ — من مواصفات الجهاز نفسه.

class _UsedIphoneBadges extends StatelessWidget {
  const _UsedIphoneBadges({required this.product});
  final Product product;
  String? _spec(String label) {
    for (final spec in product.specifications) {
      if (spec.labelAr.trim() == label) return spec.valueAr.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final storage = _spec('المساحة');
    final battery = _spec('نسبة البطارية');
    final storageLabel = storage == null
        ? null
        : '${storage.replaceAll(RegExp(r'[^0-9]'), '')}GB';
    Widget badge(IconData icon, String label) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        border: Border.all(color: AppColors.primary),
        borderRadius: AppRadii.pillBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (storageLabel != null && storageLabel != 'GB')
          badge(Icons.storage_outlined, storageLabel),
        if (battery != null && battery.isNotEmpty)
          badge(Icons.battery_full_outlined, battery),
      ],
    );
  }
}

class _UsedIphoneSummary extends StatelessWidget {
  const _UsedIphoneSummary({required this.product});

  final Product product;

  String? _spec(String label) {
    for (final spec in product.specifications) {
      if (spec.labelAr.trim() == label) return spec.valueAr.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final storage = _spec('المساحة');
    final battery = _spec('نسبة البطارية');
    final box = _spec('العلبة');
    final storageLabel = storage == null
        ? null
        : storage.contains('جيجا')
        ? '${storage.replaceAll(RegExp(r'[^0-9]'), '')}GB'
        : storage;
    final labels = <String>[
      if (storageLabel != null && storageLabel.isNotEmpty) storageLabel,
      if (battery != null && battery.isNotEmpty) 'بطارية $battery',
      if (box != null && box.isNotEmpty) box,
    ];
    if (labels.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacing.xSmall,
      runSpacing: AppSpacing.xSmall,
      children: [
        for (final label in labels)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.small,
              vertical: AppSpacing.xSmall,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              border: Border.all(color: AppColors.primary),
              borderRadius: AppRadii.pillBorderRadius,
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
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
              AspectRatio(
                aspectRatio: 0.88,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: urls.length,
                  onPageChanged: (index) =>
                      setState(() => _selectedIndex = index),
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.all(AppSpacing.small),
                    child: AppImage(
                      imageUrl: urls[index],
                      aspectRatio: 0.88,
                      fit: BoxFit.contain,
                      icon: Icons.devices_other_outlined,
                      // الصورة المعزولة الأصلية 1600px: فك تشفيرها
                      // كاملة من غير تصغير.
                      memCacheWidth: 1600,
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
    final specifications = product.id.startsWith('used-')
        ? product.specifications
              .where((spec) => spec.labelAr.trim() != 'الكمية')
              .toList(growable: false)
        : product.specifications;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < specifications.length; index++)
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
                          specifications[index].labelFor(locale),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.secondaryText),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.small),
                      Flexible(
                        child: Text(
                          specifications[index].valueFor(locale),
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

/// Same as the website YouTubeReviewBanner: mobile cover image shown in
/// an aspect-video box, tap plays the video inline in the same box —
/// never an external page. Products without their own video fall back to
/// the channel Short, exactly like the website.
class _VideoReviewBanner extends StatefulWidget {
  const _VideoReviewBanner({required this.product});

  final Product product;

  @override
  State<_VideoReviewBanner> createState() => _VideoReviewBannerState();
}

class _VideoReviewBannerState extends State<_VideoReviewBanner> {
  static const _defaultChannelVideoId = 'r0rasI_V_IU';
  bool _playing = false;
  int _coverIndex = 0;
  WebViewController? _controller;

  String? get _ownVideoId {
    final uri = Uri.tryParse(widget.product.videoReviewUrl ?? '');
    if (uri == null || uri.scheme != 'https') return null;
    String? id;
    if (uri.host == 'youtu.be') {
      id = uri.pathSegments.firstOrNull;
    } else if (const {
      'youtube.com',
      'www.youtube.com',
      'm.youtube.com',
    }.contains(uri.host)) {
      id = uri.path == '/watch'
          ? uri.queryParameters['v']
          : RegExp(r'^/(?:embed|shorts|live)/([^/]+)')
                .firstMatch(uri.path)
                ?.group(1);
    }
    return id != null && RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id)
        ? id
        : null;
  }

  List<String> get _coverSources => [
    if (widget.product.videoCoverMobileUrl?.isNotEmpty ?? false)
      widget.product.videoCoverMobileUrl!,
    if (_ownVideoId != null)
      'https://i.ytimg.com/vi/$_ownVideoId/maxresdefault.jpg',
    if (_ownVideoId != null)
      'https://i.ytimg.com/vi/$_ownVideoId/hqdefault.jpg',
    if (widget.product.imageUrl?.isNotEmpty ?? false) widget.product.imageUrl!,
  ];

  void _play(String videoId) {
    // Inline embed in the same box; never an external page. Platforms
    // without a WebView implementation keep the same box as a placeholder.
    WebViewController? controller;
    try {
      controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.black)
        ..loadRequest(
          Uri.parse(
            'https://www.youtube-nocookie.com/embed/$videoId?autoplay=1&rel=0&playsinline=1',
          ),
        );
    } catch (_) {
      controller = null;
    }
    setState(() {
      _controller = controller;
      _playing = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final ownId = _ownVideoId;
    final videoId = ownId ?? _defaultChannelVideoId;
    final covers = _coverSources;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isAr ? 'فيديو شرح المنتج' : 'Product explanation video',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.xSmall),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              key: const ValueKey<String>('video-review-box'),
              color: const Color(0xFF181818),
              child: _playing
                  ? (_controller != null
                        ? WebViewWidget(
                            key: const ValueKey<String>('video-review-player'),
                            controller: _controller!,
                          )
                        : const Center(
                            key: ValueKey<String>('video-review-player'),
                            child: Icon(
                              Icons.play_circle_fill,
                              color: Colors.white,
                              size: 48,
                            ),
                          ))
                  : InkWell(
                      key: const ValueKey<String>('video-review-cover'),
                      onTap: () => _play(videoId),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (covers.isNotEmpty)
                            Image.network(
                              covers[_coverIndex.clamp(0, covers.length - 1)],
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                if (_coverIndex < covers.length - 1) {
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (mounted) {
                                      setState(() => _coverIndex++);
                                    }
                                  });
                                }
                                return const ColoredBox(
                                  color: Color(0xFF181818),
                                );
                              },
                            ),
                          const ColoredBox(color: Color(0x26000000)),
                          PositionedDirectional(
                            start: 12,
                            top: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.play_circle_fill,
                                    size: 16,
                                    color: Color(0xFFFF0033),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'YouTube',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withValues(alpha: 0.45),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow,
                                    size: 26,
                                    color: Colors.white,
                                  ),
                                ),
                                if (ownId == null) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    isAr
                                        ? 'شاهد على قناة One Zero Three'
                                        : 'Watch on the One Zero Three channel',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// شريحة اختيار متغير (مقاس/لون) بنقطة لون لو المتغير له لون،
/// والمتغير اللي خلص مخزونه باين ومش قابل للاختيار.
class _VariantChip extends StatelessWidget {
  const _VariantChip({
    required this.variant,
    required this.locale,
    required this.selected,
    required this.onSelected,
  });

  final ProductVariant variant;
  final Locale locale;
  final bool selected;
  final VoidCallback? onSelected;

  Color? get _swatch {
    final hex = variant.colorHex?.replaceAll('#', '').trim() ?? '';
    if (hex.length != 6) return null;
    final value = int.tryParse(hex, radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }

  @override
  Widget build(BuildContext context) {
    final label = variant.labelFor(locale);
    final swatch = _swatch;
    return ChoiceChip(
      selected: selected,
      onSelected: onSelected == null ? null : (_) => onSelected!(),
      avatar: swatch == null
          ? null
          : Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: swatch,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder),
              ),
            ),
      label: Text(
        variant.inStock
            ? label
            : '$label (${locale.languageCode == 'ar' ? 'غير متاح' : 'sold out'})',
      ),
      selectedColor: AppColors.primary.withValues(alpha: 0.14),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.cardBorder,
      ),
      labelStyle: TextStyle(
        color: variant.inStock
            ? (selected ? AppColors.primary : AppColors.primaryText)
            : AppColors.secondaryText,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

/// بلوك «المميزات»/«المواصفات»/«الاستخدامات» واحد: العنوان، وبعده
/// النص، وبعده التصميم بعرض الشاشة الكامل كامل من غير قص. اللي فاضي من
/// النص/الصورة ما بيظهرش، والبلوك الفاضي كله بيختفي بعنوانه،
/// والصورة بتتحمل بأصلها من غير أي تصغير/ضغط.
class _DescriptionBlock extends StatelessWidget {
  const _DescriptionBlock({required this.block, required this.title});

  final ProductDescriptionBlock block;
  final String title;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final body = block.bodyFor(locale);
    if (body.isEmpty && !block.hasImage) return const SizedBox.shrink();
    return Column(
      key: ValueKey<String>('product-description-block-${block.sortOrder}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.large),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (body.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            body,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.secondaryText),
          ),
        ],
        if (block.hasImage) ...[
          const SizedBox(height: AppSpacing.small),
          _DescriptionBlockBanner(
            key: ValueKey<String>(
              'product-description-banner-${block.sortOrder}',
            ),
            imageUrl: block.imageUrl!,
          ),
        ],
      ],
    );
  }
}

/// تصميم البلوك بعرض الشاشة الكامل حافة لحافة وبأبعاده الأصلية.
/// لو الصورة وقعت البانر بيختفي بدل ما يسيب بوكس فاضي.
class _DescriptionBlockBanner extends StatefulWidget {
  const _DescriptionBlockBanner({required this.imageUrl, super.key});

  final String imageUrl;

  @override
  State<_DescriptionBlockBanner> createState() =>
      _DescriptionBlockBannerState();
}

class _DescriptionBlockBannerState extends State<_DescriptionBlockBanner> {
  bool _failed = false;

  @override
  void didUpdateWidget(_DescriptionBlockBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) _failed = false;
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const SizedBox.shrink();
    // التصميم بعرض الشاشة الكامل حافة لحافة: بيكسر هوامش الصفحة
    // (16 من كل ناحية)، كامل من غير قص ولا جوانب بيضا ولا إطار،
    // وبنسبة أبعاده الأصلية زي ما هو من غير أي ضغط.
    final screenWidth = MediaQuery.sizeOf(context).width;
    return LayoutBuilder(
      builder: (context, constraints) {
        final factor = constraints.maxWidth > 0
            ? screenWidth / constraints.maxWidth
            : 1.0;
        return FractionallySizedBox(
          widthFactor: factor,
          child: Image.network(
            widget.imageUrl,
            width: screenWidth,
            fit: BoxFit.fitWidth,
            errorBuilder: (context, error, stackTrace) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && !_failed) setState(() => _failed = true);
              });
              return const SizedBox.shrink();
            },
          ),
        );
      },
    );
  }
}
