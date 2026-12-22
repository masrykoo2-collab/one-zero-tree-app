import 'package:material_ui/material_ui.dart';

import '../../../../design_system/tokens/app_colors.dart';
import '../../../../shared/widgets/app_image.dart';

/// Real store imagery (the website hero slides) shown on each welcome page.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    required this.page,
    required this.imageUrl,
    required this.width,
    super.key,
  });

  final int page;
  final String imageUrl;
  final double width;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AppImage(
                imageUrl: imageUrl,
                // Same portrait ratio as the website hero slides.
                aspectRatio: 1080 / 1242,
                fit: BoxFit.cover,
                icon: Icons.storefront_outlined,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
