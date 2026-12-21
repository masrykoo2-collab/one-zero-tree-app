import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers/app_locale_provider.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../onboarding/application/onboarding_providers.dart';
import '../../../onboarding/presentation/pages/onboarding_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const String route = '/splash';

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
      backgroundColor: AppColors.creatorDark,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                strings.appName,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: AppColors.accentOnDark),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: .08),
              const SizedBox(height: AppSpacing.small),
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
                    color: AppColors.accentOnDark,
                    strokeWidth: 2,
                  ),
                )
              else
                ErrorState(onRetry: _retryStartup),
            ],
          ),
        ),
      ),
    );
  }
}
