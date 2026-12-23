import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../design_system/theme/app_theme.dart';
import '../features/products/application/catalog_providers.dart';
import 'providers/app_locale_provider.dart';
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

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(languageCode: locale.languageCode),
      locale: locale,
      supportedLocales: AppConfig.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
    );
  }
}
