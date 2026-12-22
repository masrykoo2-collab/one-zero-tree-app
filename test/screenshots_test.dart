import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/app/app.dart';
import 'package:one_zero_three_app/app/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';

import 'catalog_fixture.dart';

Future<void> loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    arabic.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$f.ttf'));
  }
  await arabic.load();
  final iconsFile = File(
    '${Platform.environment['HOME']}/workspace/tools/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconsFile.existsSync()) {
    final bytes = iconsFile.readAsBytesSync();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(Future.value(ByteData.view(bytes.buffer)));
    await icons.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
  });

  final pages = <String, String>{
    '01-splash': '/splash',
    '02-onboarding': '/onboarding',
    '03-home': '/home',
    '03b-home-categories': '/home',
    '03c-home-offers': '/home',
    '04-categories': '/categories',
    '05-category-products': '/categories/speakers/products',
    '06-product-details': '/products/kisonli-c100',
    '07-search': '/search',
    '08-cart': '/cart',
    '09-checkout': '/checkout',
    '10-tracking': '/tracking',
    '11-account': '/account',
    '12-favorites': '/favorites',
  };

  for (final entry in pages.entries) {
    testWidgets('screenshot ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'app_locale': 'ar',
        'onboarding_completed_v1': entry.key != '02-onboarding',
      });
      final container = ProviderContainer(
        overrides: [
          catalogDataProvider.overrideWithValue(loadCatalogFixture()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const OneZeroThreeApp(),
        ),
      );
      if (entry.value == '/splash') {
        // Splash navigates away after 1250ms, so capture it before that.
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      } else {
        await tester.pump(const Duration(milliseconds: 1800));
        container.read(appRouterProvider).go(entry.value);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pump(const Duration(milliseconds: 800));
      }
      if (entry.key.startsWith('03b') || entry.key.startsWith('03c')) {
        final offset = entry.key.startsWith('03b') ? -950.0 : -2150.0;
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          Offset(0, offset),
        );
        await tester.pump(const Duration(milliseconds: 600));
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 4)),
      );
      await tester.pump();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screenshots/${entry.key}.png'),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 15));
    });
  }
}
