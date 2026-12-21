import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/categories/domain/entities/product_category.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_pressable.dart';

class HomeCategoryCard extends StatelessWidget {
  const HomeCategoryCard({
    required this.category,
    required this.productCount,
    required this.onTap,
    super.key,
  });

  final ProductCategory category;
  final int productCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final strings = AppStrings.of(context);
    final categoryName = category.nameFor(locale);

    return AppPressable(
      key: ValueKey<String>('home-category-${category.id}'),
      enabled: !category.comingSoon,
      onPressed: category.comingSoon ? null : onTap,
      semanticLabel: category.comingSoon
          ? '$categoryName, ${strings.soon}'
          : categoryName,
      borderRadius: AppRadii.cardBorderRadius,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.small),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AppImage(
                    imageUrl: category.imageUrl,
                    aspectRatio: 1.4,
                    icon: _categoryIcon(category.id),
                  ),
                  if (category.comingSoon)
                    PositionedDirectional(
                      top: AppSpacing.xSmall,
                      start: AppSpacing.xSmall,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xSmall,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: AppRadii.pillBorderRadius,
                        ),
                        child: Text(
                          strings.soon,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                categoryName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '$productCount · ${strings.categoryCountDemo}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon(String categoryId) => switch (categoryId) {
    'audio' => Icons.mic_none_rounded,
    'creator' => Icons.video_camera_back_outlined,
    'lighting' => Icons.light_mode_outlined,
    'charging' => Icons.bolt_outlined,
    'mobile' => Icons.devices_other_outlined,
    'storage' => Icons.storage_outlined,
    _ => Icons.category_outlined,
  };
}
