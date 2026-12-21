import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_motion.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_pressable.dart';
import '../../data/home_banner_content.dart';

class HeroBannerSlider extends StatefulWidget {
  const HeroBannerSlider({super.key});

  @override
  State<HeroBannerSlider> createState() => _HeroBannerSliderState();
}

class _HeroBannerSliderState extends State<HeroBannerSlider> {
  late final PageController _controller;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.96);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final strings = AppStrings.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      children: [
        SizedBox(
          height: 224,
          child: PageView.builder(
            controller: _controller,
            itemCount: homeBanners.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final banner = homeBanners[index];
              final isArabic = locale.languageCode == 'ar';
              final title = isArabic ? banner.titleAr : banner.titleEn;
              final description = isArabic
                  ? banner.descriptionAr
                  : banner.descriptionEn;

              final slide = Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: AppSpacing.xSmall,
                ),
                child: AppPressable(
                  key: ValueKey<String>('home-hero-${banner.categoryId}'),
                  onPressed: () =>
                      context.push('/categories/${banner.categoryId}/products'),
                  semanticLabel: '$title. ${strings.exploreCategory}',
                  borderRadius: AppRadii.cardBorderRadius,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 600;
                        final artworkSize = (constraints.maxWidth * 0.31)
                            .clamp(76.0, 164.0)
                            .toDouble();

                        return Padding(
                          padding: const EdgeInsets.all(AppSpacing.medium),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: isWide
                                          ? Theme.of(context)
                                                .textTheme
                                                .headlineMedium
                                          : Theme.of(context)
                                                .textTheme
                                                .titleLarge,
                                    ),
                                    const SizedBox(height: AppSpacing.xSmall),
                                    Text(
                                      description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: AppColors.secondaryText,
                                          ),
                                    ),
                                    const SizedBox(height: AppSpacing.small),
                                    _ExploreAction(
                                      label: strings.exploreCategory,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.small),
                              SizedBox(
                                width: artworkSize,
                                child: AppImage(
                                  imageUrl: null,
                                  aspectRatio: 1,
                                  icon: _categoryIcon(banner.categoryId),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
              return reduceMotion
                  ? slide
                  : slide.animate().fadeIn(duration: AppMotion.sectionEntry);
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xSmall),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var index = 0; index < homeBanners.length; index++)
              AppPressable(
                key: ValueKey<String>('home-hero-page-$index'),
                onPressed: () => _controller.animateToPage(
                  index,
                  duration: reduceMotion ? Duration.zero : AppMotion.carousel,
                  curve: AppMotion.standardCurve,
                ),
                semanticLabel: strings.homeSlideLabel(
                  index + 1,
                  homeBanners.length,
                ),
                borderRadius: AppRadii.pillBorderRadius,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : AppMotion.carousel,
                      curve: AppMotion.standardCurve,
                      width: index == _currentPage ? 20 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: index == _currentPage
                            ? AppColors.primary
                            : AppColors.cardBorder,
                        borderRadius: AppRadii.pillBorderRadius,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  IconData _categoryIcon(String categoryId) => switch (categoryId) {
    'audio' => Icons.mic_none_rounded,
    'creator' => Icons.video_camera_back_outlined,
    'lighting' => Icons.light_mode_outlined,
    'charging' => Icons.bolt_outlined,
    'mobile' => Icons.devices_other_outlined,
    'storage' => Icons.storage_outlined,
    _ => Icons.devices_other_outlined,
  };
}

class _ExploreAction extends StatelessWidget {
  const _ExploreAction({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadii.buttonBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.arrow_forward_rounded,
            color: AppColors.onPrimary,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.xSmall),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: AppColors.onPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
