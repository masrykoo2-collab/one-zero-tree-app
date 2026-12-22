import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_motion.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import 'onboarding_illustration.dart';

class OnboardingPageContent extends StatelessWidget {
  const OnboardingPageContent({
    required this.page,
    required this.title,
    required this.description,
    required this.imageUrl,
    super.key,
  });

  final int page;
  final String title;
  final String description;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height;
        final imageWidth = math
            .min(
              constraints.maxWidth - AppSpacing.large * 2,
              math.min(availableHeight * 0.44, 320.0),
            )
            .clamp(180.0, 320.0)
            .toDouble();

        final content = SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: availableHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.large,
                vertical: AppSpacing.medium,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OnboardingIllustration(
                    page: page,
                    imageUrl: imageUrl,
                    width: imageWidth,
                  ),
                  const SizedBox(height: AppSpacing.large),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.secondaryText, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        );

        if (reduceMotion) return content;
        return content
            .animate(key: ValueKey<String>('onboarding-page-$page'))
            .fadeIn(duration: AppMotion.sectionEntry)
            .slideY(
              begin: 0.025,
              duration: AppMotion.sectionEntry,
              curve: AppMotion.standardCurve,
            );
      },
    );
  }
}
