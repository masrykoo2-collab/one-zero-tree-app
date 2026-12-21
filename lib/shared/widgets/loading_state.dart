import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';
import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_radii.dart';
import '../../design_system/tokens/app_spacing.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({this.itemCount = 3, super.key});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        label: AppStrings.of(context).loading,
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.all(AppSpacing.medium),
          itemCount: itemCount,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.small),
          itemBuilder: (context, index) => Container(
            height: 112,
            padding: const EdgeInsets.all(AppSpacing.small),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.cardBorder),
              borderRadius: AppRadii.cardBorderRadius,
            ),
            child: Row(
              children: [
                const _SkeletonShape(
                  width: 88,
                  height: double.infinity,
                  borderRadius: AppRadii.buttonBorderRadius,
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonLine(width: 120),
                      const SizedBox(height: AppSpacing.small),
                      const _SkeletonLine(width: double.infinity),
                      const SizedBox(height: AppSpacing.small),
                      const _SkeletonLine(width: 72),
                    ],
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

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return _SkeletonShape(
      width: width,
      height: 10,
      borderRadius: AppRadii.pillBorderRadius,
    );
  }
}

class _SkeletonShape extends StatelessWidget {
  const _SkeletonShape({
    required this.height,
    required this.borderRadius,
    this.width,
  });

  final double? width;
  final double height;
  final BorderRadiusGeometry borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.cardBorder.withValues(alpha: 0.45),
            borderRadius: borderRadius,
          ),
        )
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .fade(begin: 0.55, end: 0.9, duration: 900.ms);
  }
}
