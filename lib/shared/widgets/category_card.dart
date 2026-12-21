import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_radii.dart';
import '../../design_system/tokens/app_spacing.dart';
import '../../features/categories/domain/entities/product_category.dart';
import 'app_image.dart';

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
                    icon: Icons.category_outlined,
                  ),
                  if (category.comingSoon)
                    PositionedDirectional(
                      top: AppSpacing.small,
                      start: AppSpacing.small,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.small,
                          vertical: AppSpacing.xSmall / 2,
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
              const SizedBox(height: AppSpacing.small),
              Text(
                category.nameFor(locale),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xSmall / 2),
              Text(
                '$productCount · ${strings.categoryCountDemo}',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
