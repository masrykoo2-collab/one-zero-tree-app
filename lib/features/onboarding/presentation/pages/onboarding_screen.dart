import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_motion.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../application/onboarding_providers.dart';
import '../widgets/onboarding_page_content.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  static const String route = '/onboarding';

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _pageCount = 3;

  late final PageController _pageController;
  int _currentPage = 0;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);

    try {
      await ref.read(onboardingPreferencesRepositoryProvider).markCompleted();
      if (mounted) context.go('/home');
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'onboarding',
          context: ErrorDescription('while saving onboarding completion'),
        ),
      );
      if (!mounted) return;
      setState(() => _isCompleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).onboardingSaveFailed)),
      );
    }
  }

  void _onPrimaryAction() {
    if (_isCompleting) return;
    if (_currentPage == _pageCount - 1) {
      unawaited(_completeOnboarding());
      return;
    }

    final nextPage = _currentPage + 1;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(nextPage);
    } else {
      unawaited(
        _pageController.nextPage(
          duration: AppMotion.carousel,
          curve: AppMotion.standardCurve,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pages = [
      (
        strings.onboardingFirstTitle,
        strings.onboardingFirstDescription,
        'https://wan-zero-three.vercel.app/images/homepage/Slider1.webp',
      ),
      (
        strings.onboardingSecondTitle,
        strings.onboardingSecondDescription,
        'https://wan-zero-three.vercel.app/images/homepage/Slider2.png',
      ),
      (
        strings.onboardingThirdTitle,
        strings.onboardingThirdDescription,
        'https://wan-zero-three.vercel.app/images/homepage/Slider3.png',
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.medium,
                AppSpacing.small,
                AppSpacing.medium,
                0,
              ),
              child: Row(
                children: [
                  Image.network(
                    'https://wan-zero-three.vercel.app/images/logo.png',
                    height: 40,
                    errorBuilder: (context, error, stackTrace) => Text(
                      strings.appName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: _isCompleting
                        ? null
                        : () => unawaited(_completeOnboarding()),
                    icon: const Icon(Icons.skip_next_rounded, size: 18),
                    label: Text(strings.onboardingSkip),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.card,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.pillBorderRadius,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pageCount,
                onPageChanged: (page) => setState(() => _currentPage = page),
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return OnboardingPageContent(
                    key: ValueKey<int>(index),
                    page: index,
                    title: page.$1,
                    description: page.$2,
                    imageUrl: page.$3,
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.large,
                AppSpacing.small,
                AppSpacing.large,
                AppSpacing.large,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    liveRegion: true,
                    label: strings.onboardingPageStatus(
                      _currentPage + 1,
                      _pageCount,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _pageCount,
                        (index) => AnimatedContainer(
                          duration: reduceMotion
                              ? Duration.zero
                              : AppMotion.carousel,
                          curve: AppMotion.standardCurve,
                          width: index == _currentPage ? 24 : 7,
                          height: 7,
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xSmall / 2,
                          ),
                          decoration: BoxDecoration(
                            color: index == _currentPage
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outline,
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.large),
                  PrimaryButton(
                    label: _currentPage == _pageCount - 1
                        ? strings.onboardingFinish
                        : strings.onboardingContinue,
                    onPressed: _isCompleting ? null : _onPrimaryAction,
                    isLoading: _isCompleting,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
