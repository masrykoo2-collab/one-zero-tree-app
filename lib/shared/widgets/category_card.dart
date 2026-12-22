import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_radii.dart';
import '../../design_system/tokens/app_spacing.dart';
import '../../features/categories/domain/entities/product_category.dart';
import 'app_image.dart';

/// Category card matching the One Zero Three website: white rounded card,
/// real category image, name and product count.
class CategoryCard extends StatelessWidget {
  const CategoryCard({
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
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: category.comingSoon ? null : onTap,
        borderRadius: AppRadii.cardBorderRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.small),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AppImage(
                    imageUrl: category.imageUrl,
                    aspectRatio: 1.35,
                    fit: BoxFit.contain,
                    icon: Icons.category_outlined,
                  ),
                  if (category.comingSoon)
                    PositionedDirectional(
                      top: AppSpacing.xSmall,
                      start: AppSpacing.xSmall,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.small,
                          vertical: AppSpacing.xSmall / 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: AppRadii.pillBorderRadius,
                        ),
                        child: Text(
                          strings.soon,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.onPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
              SizedBox(
                height: 42,
                child: Text(
                  category.nameFor(locale),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xSmall / 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$productCount ${strings.categoryCountDemo}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                  if (!category.comingSoon)
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
