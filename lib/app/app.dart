import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../design_system/components/glass_surface.dart';
import '../design_system/theme/app_theme.dart';
import '../features/products/application/catalog_providers.dart';
import 'providers/app_locale_provider.dart';
import 'providers/app_theme_provider.dart';
import '../design_system/tokens/app_colors.dart';
import 'router/app_router.dart';

class OneZeroThreeApp extends ConsumerStatefulWidget {
  const OneZeroThreeApp({super.key});

  @override
  ConsumerState<OneZeroThreeApp> createState() => _OneZeroThreeAppState();
}

class _OneZeroThreeAppState extends ConsumerState<OneZeroThreeApp>
    with WidgetsBindingObserver {
  Timer? _stockTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Dashboard quantity/price changes appear without restarting the app.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => refreshCatalogStockState(ref),
    );
    _stockTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refreshCatalogStockState(ref),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshCatalogStockState(ref);
    }
  }

  @override
  void dispose() {
    _stockTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(appLocaleProvider);
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    AppColors.isDark = themeMode == ThemeMode.dark;

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(languageCode: locale.languageCode),
      darkTheme: AppTheme.darkTheme(languageCode: locale.languageCode),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppConfig.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
      // Calm brand-tinted gradient behind every page; scaffolds are
      // transparent so glass surfaces refract it. Splash keeps its own
      // background, and the Dock/Coverflow/Sign In Flo/receipt widgets
      // themselves are untouched.
      builder: (context, child) =>
          GlassBackground(child: child ?? const SizedBox.shrink()),
    );
  }
}
