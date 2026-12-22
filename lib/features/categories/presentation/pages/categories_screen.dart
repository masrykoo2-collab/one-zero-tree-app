import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/category_card.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/responsive_content.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider);

    final countsByCategory = <String, int>{};
    for (final product in products) {
      countsByCategory.update(
        product.categoryId,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }

    return Column(
      children: [
        AppHeader(
          title: strings.allCategories,
          actions: [
            IconButton(
              tooltip: strings.search,
              onPressed: () => context.push('/search'),
              icon: const Icon(Icons.search),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              strings.isArabic
                  ? '${categories.length} فئة · ${products.length} منتج'
                  : '${categories.length} categories · ${products.length} products',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.secondaryText),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Expanded(
          child: categories.isEmpty
              ? EmptyState(
                  title: strings.homeCategoriesEmptyTitle,
                  message: strings.homeCategoriesEmptyBody,
                  icon: Icons.category_outlined,
                )
              : ResponsiveContent(
                  maxWidth: 900,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth >= 700
                          ? 3
                          : 2;
                      final tileWidth =
                          (constraints.maxWidth -
                              AppSpacing.small * (crossAxisCount - 1)) /
                          crossAxisCount;
                      final itemExtent =
                          ((tileWidth - AppSpacing.small * 2) / 1.35) + 126;
                      return GridView.builder(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.large,
                        ),
                        itemCount: categories.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: AppSpacing.small,
                          mainAxisSpacing: AppSpacing.small,
                          mainAxisExtent: itemExtent,
                        ),
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          return CategoryCard(
                            category: category,
                            productCount: countsByCategory[category.id] ?? 0,
                            onTap: () => context.push(
                              '/categories/${category.id}/products',
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
