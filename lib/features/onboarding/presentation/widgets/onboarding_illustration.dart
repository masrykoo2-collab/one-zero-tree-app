import 'package:material_ui/material_ui.dart';

import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';

class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    required this.page,
    required this.size,
    super.key,
  });

  final int page;
  final double size;

  static const _mainIcons = [
    Icons.category_outlined,
    Icons.search_rounded,
    Icons.shopping_bag_outlined,
  ];

  static const _detailIcons = [
    Icons.devices_outlined,
    Icons.photo_outlined,
    Icons.shopping_cart_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final mainIcon = _mainIcons[page];
    final detailIcon = _detailIcons[page];

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size * 0.76,
              height: size * 0.76,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: AppRadii.cardBorderRadius,
                border: const Border.fromBorderSide(
                  BorderSide(color: AppColors.cardBorder),
                ),
              ),
              child: Icon(
                mainIcon,
                size: size * 0.34,
                color: AppColors.primary,
              ),
            ),
            PositionedDirectional(
              top: size * 0.08,
              end: size * 0.04,
              child: _FloatingIcon(icon: detailIcon, size: size * 0.22),
            ),
            PositionedDirectional(
              bottom: size * 0.08,
              start: size * 0.02,
              child: _FloatingIcon(
                icon: Icons.check_rounded,
                size: size * 0.2,
                filled: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingIcon extends StatelessWidget {
  const _FloatingIcon({
    required this.icon,
    required this.size,
    this.filled = false,
  });

  final IconData icon;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled
            ? AppColors.primary
            : AppColors.primary.withValues(alpha: 0.08),
        shape: BoxShape.circle,
        border: filled
            ? null
            : Border.all(color: AppColors.primary.withValues(alpha: 0.16)),
      ),
      child: Icon(
        icon,
        size: size * 0.48,
        color: filled ? AppColors.onPrimary : AppColors.primary,
      ),
    );
  }
}
