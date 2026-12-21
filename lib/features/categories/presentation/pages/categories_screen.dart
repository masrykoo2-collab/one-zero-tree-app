import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/products/application/catalog_providers.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/category_card.dart';
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/responsive_content.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider);

    return Column(
      children: [
        AppHeader(title: strings.allCategories),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: DemoDataNotice(),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Expanded(
          child: ResponsiveContent(
            maxWidth: 760,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth = (constraints.maxWidth - AppSpacing.small) / 2;
                final itemExtent =
                    ((tileWidth - AppSpacing.small * 2) / 1.35) + 120;
                return GridView.builder(
                  padding: const EdgeInsets.only(bottom: AppSpacing.large),
                  itemCount: categories.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSpacing.small,
                    mainAxisSpacing: AppSpacing.small,
                    mainAxisExtent: itemExtent,
                  ),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final count = products
                        .where((product) => product.categoryId == category.id)
                        .length;
                    return CategoryCard(
                      category: category,
                      productCount: count,
                      onTap: () =>
                          context.push('/categories/${category.id}/products'),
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
