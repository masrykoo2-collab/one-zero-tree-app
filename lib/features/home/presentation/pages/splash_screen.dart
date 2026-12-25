import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers/app_locale_provider.dart';
import '../../../../app/providers/app_theme_provider.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../onboarding/application/onboarding_providers.dart';
import '../../../onboarding/presentation/pages/onboarding_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const String route = '/splash';

  /// شعار الموقع نفسه.
  static const String logoUrl =
      'https://wan-zero-three.vercel.app/images/logo.png';

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;
  bool _minimumSplashDurationElapsed = false;
  bool _hasNavigated = false;
  String? _destination;
  Object? _startupError;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1250), () {
      _minimumSplashDurationElapsed = true;
      _navigateWhenReady();
    });
    unawaited(_resolveStartupRoute());
  }

  Future<void> _resolveStartupRoute() async {
    try {
      await ref.read(appLocaleProvider.notifier).restoreLocale();
      await ref.read(appThemeModeProvider.notifier).restore();
      final onboardingCompleted = await ref
          .read(onboardingPreferencesRepositoryProvider)
          .hasCompletedOnboarding();
      if (!mounted) return;
      setState(() {
        _destination = onboardingCompleted ? '/home' : OnboardingScreen.route;
        _startupError = null;
      });
      _navigateWhenReady();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'app startup',
          context: ErrorDescription('while restoring local app preferences'),
        ),
      );
      if (!mounted) return;
      setState(() => _startupError = error);
    }
  }

  void _navigateWhenReady() {
    final destination = _destination;
    if (!mounted ||
        !_minimumSplashDurationElapsed ||
        destination == null ||
        _hasNavigated) {
      return;
    }
    _hasNavigated = true;
    context.go(destination);
  }

  void _retryStartup() {
    setState(() => _startupError = null);
    unawaited(_resolveStartupRoute());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.large),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                      width: 148,
                      height: 148,
                      padding: const EdgeInsets.all(AppSpacing.medium),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: AppColors.cardBorder),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: AppRadii.cardBorderRadius,
                        child: Image.network(
                          SplashScreen.logoUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const _LogoFallback(),
                          loadingBuilder: (context, child, progress) =>
                              progress == null ? child : const _LogoFallback(),
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 400.ms)
                    .scale(
                      begin: const Offset(0.94, 0.94),
                      end: const Offset(1, 1),
                      duration: 400.ms,
                      curve: Curves.easeOutCubic,
                    ),
                const SizedBox(height: AppSpacing.large),
                Text(
                  strings.appName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.w800,
                  ),
                ).animate().fadeIn(duration: 400.ms).slideY(begin: .08),
                const SizedBox(height: AppSpacing.xSmall),
                Text(
                  strings.tagline,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.secondaryText),
                ),
                const SizedBox(height: AppSpacing.xLarge),
                if (_startupError == null)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  )
                else
                  ErrorState(onRetry: _retryStartup),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoFallback extends StatelessWidget {
  const _LogoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.07),
      alignment: Alignment.center,
      child: const Text(
        '103',
        style: TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.w900,
          color: AppColors.primary,
          letterSpacing: 1,
        ),
      ),
    );
  }
}
