import 'dart:ui';

import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_motion.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../features/categories/application/category_picker_provider.dart';
import '../../../../features/categories/domain/entities/product_category.dart';
import '../../../../shared/widgets/app_bottom_navigation.dart';
import '../../../../shared/widgets/app_pressable.dart';

Future<String?> showCategoryPickerSheet(BuildContext context) {
  final strings = AppStrings.of(context);
  final size = MediaQuery.sizeOf(context);
  final safeBottom = MediaQuery.paddingOf(context).bottom;
  final reduceMotion = MediaQuery.disableAnimationsOf(context);

  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: strings.close,
    barrierColor: Colors.transparent,
    transitionDuration: reduceMotion ? Duration.zero : AppMotion.sectionEntry,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _CategoryPickerOverlay(
        bottomOffset: safeBottom + AppBottomNavigation.categoryPickerClearance,
        maxHeight: size.height * 0.76,
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curvedAnimation = animation.drive(
        CurveTween(curve: AppMotion.standardCurve),
      );
      return FadeTransition(
        opacity: curvedAnimation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: child,
        ),
      );
    },
  );
}

class _CategoryPickerOverlay extends StatelessWidget {
  const _CategoryPickerOverlay({
    required this.bottomOffset,
    required this.maxHeight,
  });

  final double bottomOffset;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final blur = reduceMotion ? 3.5 : 6.0;

    return Material(
      type: MaterialType.transparency,
      child: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context, rootNavigator: true).pop(),
                child: ExcludeSemantics(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                    child: ColoredBox(
                      color: AppColors.primaryText.withValues(alpha: 0.18),
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: AppSpacing.medium,
              end: AppSpacing.medium,
              bottom: bottomOffset,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 448,
                    maxHeight: maxHeight,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: const _CategoryPickerPanel(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPickerPanel extends ConsumerWidget {
  const _CategoryPickerPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final categories = ref.watch(categoryPickerCategoriesProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: AppRadii.cardBorderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: reduceMotion ? 0 : 12,
          sigmaY: reduceMotion ? 0 : 12,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.card.withValues(alpha: 0.88),
            borderRadius: AppRadii.cardBorderRadius,
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryText.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.medium,
              AppSpacing.small,
              AppSpacing.medium,
              AppSpacing.medium,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      strings.browseCategories,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Spacer(),
                    AppPressable(
                      key: const ValueKey<String>('category-picker-close'),
                      semanticLabel: strings.close,
                      borderRadius: AppRadii.pillBorderRadius,
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).pop(),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.card,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: ExcludeSemantics(
                            child: Icon(Icons.close, size: 20),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xSmall),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const columns = 4;
                    final spacing = AppSpacing.xSmall;
                    final itemWidth =
                        (constraints.maxWidth - spacing * (columns - 1)) /
                        columns;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: AppSpacing.xSmall,
                      children: [
                        for (var index = 0; index < categories.length; index++)
                          SizedBox(
                            width: itemWidth,
                            child: _CategoryPickerItem(
                              category: categories[index],
                              sortOrder: index,
                              onSelected: () => Navigator.of(
                                context,
                                rootNavigator: true,
                              ).pop(categories[index].id),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryPickerItem extends StatelessWidget {
  const _CategoryPickerItem({
    required this.category,
    required this.sortOrder,
    required this.onSelected,
  });

  final ProductCategory category;
  final int sortOrder;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final name = category.nameFor(Localizations.localeOf(context));

    return AppPressable(
      key: ValueKey<String>('category-picker-${category.id}'),
      semanticLabel: name,
      semanticSortKey: OrdinalSortKey(sortOrder.toDouble()),
      enabled: !category.comingSoon,
      onPressed: category.comingSoon ? null : onSelected,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: 36,
              height: 36,
              child: ExcludeSemantics(
                child: Icon(
                  _iconFor(category.id),
                  color: AppColors.primaryText,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xSmall / 2),
          ExcludeSemantics(
            child: Text(
              name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String categoryId) => switch (categoryId) {
    'computer' => Icons.desktop_windows_outlined,
    'speakers' => Icons.volume_up_outlined,
    'chargers' => Icons.power_outlined,
    'cables' => Icons.cable_outlined,
    'smart-watches' => Icons.watch_outlined,
    'power-bank' => Icons.battery_charging_full_outlined,
    'airpods-earbuds' => Icons.hearing_outlined,
    'headphones' => Icons.headphones_outlined,
    'lighting-photography' => Icons.wb_sunny_outlined,
    'holders' => Icons.push_pin_outlined,
    'phone-cases' => Icons.phone_android_outlined,
    'gaming' => Icons.sports_esports_outlined,
    _ => Icons.grid_view_outlined,
  };
}
