import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_motion.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/cart/application/cart_provider.dart';
import '../../../../features/cart/presentation/add_to_cart.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/app_pressable.dart';
import '../../../../shared/widgets/app_search_bar.dart';
import '../../../../shared/widgets/cart_badge_button.dart';
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../widgets/hero_banner_slider.dart';
import '../widgets/home_category_card.dart';
import '../widgets/home_empty_state.dart';
import '../widgets/home_product_card.dart';
import '../widgets/home_section_header.dart';
import '../widgets/partner_assets_notice.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final creatorSection = _CreatorSection(
      onTap: (categoryId) => context.push('/categories/$categoryId/products'),
    );

    return ResponsiveContent(
      maxWidth: 960,
      padding: EdgeInsets.zero,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xLarge),
        children: [
          AppHeader(
            actions: [
              IconButton(
                tooltip: strings.search,
                onPressed: () => context.push('/search'),
                icon: const Icon(Icons.search),
              ),
              CartBadgeButton(
                count: ref.watch(cartCountProvider),
                onPressed: () => context.go('/cart'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: Column(
              children: [
                AppSearchBar(
                  readOnly: true,
                  onTap: () => context.push('/search'),
                ),
                const SizedBox(height: AppSpacing.small),
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DemoDataNotice(),
                ),
                const SizedBox(height: AppSpacing.large),
                const HeroBannerSlider(),
                const SizedBox(height: AppSpacing.xLarge),
                HomeSectionHeader(
                  title: strings.categoriesTitle,
                  onAction: () => context.go('/categories'),
                  actionKey: const ValueKey<String>('home-categories-view-all'),
                ),
              ],
            ),
          ),
          if (categories.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.medium),
              child: HomeEmptyState(
                title: strings.homeCategoriesEmptyTitle,
                message: strings.homeCategoriesEmptyBody,
                icon: Icons.category_outlined,
              ),
            )
          else
            SizedBox(
              height: 224,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.xSmall,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: AppSpacing.small),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  final count = products
                      .where((product) => product.categoryId == category.id)
                      .length;
                  final card = SizedBox(
                    width: 172,
                    child: HomeCategoryCard(
                      category: category,
                      productCount: count,
                      onTap: () =>
                          context.push('/categories/${category.id}/products'),
                    ),
                  );
                  if (reduceMotion) return card;
                  return card
                      .animate()
                      .fadeIn(
                        delay: AppMotion.stagger * index,
                        duration: AppMotion.sectionEntry,
                      )
                      .slideY(
                        begin: .025,
                        duration: AppMotion.sectionEntry,
                        curve: AppMotion.standardCurve,
                      );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: HomeSectionHeader(
              title: strings.newArrivals,
              onAction: () => context.go('/categories'),
              actionKey: const ValueKey<String>('home-products-view-all'),
            ),
          ),
          if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.medium),
              child: HomeEmptyState(
                title: strings.homeProductsEmptyTitle,
                message: strings.homeProductsEmptyBody,
                icon: Icons.inventory_2_outlined,
              ),
            )
          else
            SizedBox(
              height: 398,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.xSmall,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: products.length > 5 ? 5 : products.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: AppSpacing.small),
                itemBuilder: (context, index) {
                  final product = products[index];
                  final card = SizedBox(
                    width: 214,
                    child: HomeProductCard(
                      product: product,
                      onTap: () => context.push('/products/${product.id}'),
                      onAdd: () => addProductToCart(context, ref, product),
                    ),
                  );
                  if (reduceMotion) return card;
                  return card
                      .animate()
                      .fadeIn(
                        delay: AppMotion.stagger * index,
                        duration: AppMotion.sectionEntry,
                      )
                      .slideY(
                        begin: .025,
                        duration: AppMotion.sectionEntry,
                        curve: AppMotion.standardCurve,
                      );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: reduceMotion
                ? creatorSection
                : creatorSection
                      .animate()
                      .fadeIn(
                        delay: AppMotion.stagger,
                        duration: AppMotion.sectionEntry,
                      )
                      .slideY(
                        begin: .025,
                        duration: AppMotion.sectionEntry,
                        curve: AppMotion.standardCurve,
                      ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HomeSectionHeader(title: strings.partners),
                const SizedBox(height: AppSpacing.small),
                const PartnerAssetsNotice(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreatorSection extends StatelessWidget {
  const _CreatorSection({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final categories = [
      (id: 'audio', icon: Icons.mic_none, label: strings.creatorAudio),
      (
        id: 'creator',
        icon: Icons.video_camera_back_outlined,
        label: strings.creatorStands,
      ),
      (
        id: 'lighting',
        icon: Icons.light_mode_outlined,
        label: strings.creatorLighting,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: AppColors.creatorDark,
        borderRadius: AppRadii.cardBorderRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.creators,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: AppColors.card, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            strings.creatorsDescription,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.card.withValues(alpha: 0.72)),
          ),
          const SizedBox(height: AppSpacing.medium),
          Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: [
              for (final item in categories)
                AppPressable(
                  key: ValueKey<String>('home-creator-${item.id}'),
                  onPressed: () => onTap(item.id),
                  semanticLabel: item.label,
                  borderRadius: AppRadii.pillBorderRadius,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.medium,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.creatorCard,
                      borderRadius: AppRadii.pillBorderRadius,
                      border: Border.all(color: AppColors.creatorBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          color: AppColors.accentOnDark,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.xSmall),
                        Text(
                          item.label,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: AppColors.card),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
