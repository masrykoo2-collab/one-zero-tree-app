import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/app/app.dart';
import 'package:one_zero_three_app/app/router/app_router.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog_fixture.dart';

/// رجوع Google/Facebook من المتصفح كان بيطلع Page Not Found
/// (GoException: no routes for location login-callback) لأن الراوتر
/// استقبل الـdeep link كصفحة. الإصلاح: تحويله لصفحة الحساب،
/// وSupabase بيكمل الجلسة من الـdeep link بشكل مستقل.
const _outDir = '../../../your_files/one-zero-three-app-screenshots';

Future<void> _loadFonts() async {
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

  test('auth callback deep link redirects to account', () {
    expect(
      authCallbackRedirect(
        Uri.parse('com.onezerothree.app://login-callback/?code=fake#'),
      ),
      '/account',
    );
    expect(
      authCallbackRedirect(
        Uri.parse(
          'com.onezerothree.app://login-callback/?error=access_denied',
        ),
      ),
      '/account',
    );
    expect(authCallbackRedirect(Uri.parse('/home')), isNull);
    expect(authCallbackRedirect(Uri.parse('/account')), isNull);
  });

  testWidgets('google callback lands on account, no Page Not Found', (
    tester,
  ) async {
    await _loadFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
    SharedPreferences.setMockInitialValues({
      'app_locale': 'ar',
      'onboarding_completed_v1': true,
      // عشان نافذة الإشعارات أول فتح ما تغطيش اسكرين الحساب.
      'notifications_permission_asked_v1': true,
    });
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OneZeroThreeApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1800));

    // نفس شكل الرجوع الحقيقي من Google (كود وهمي للاختبار بس).
    container
        .read(appRouterProvider)
        .go('com.onezerothree.app://login-callback/?code=fake-test-code#');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();

    expect(find.textContaining('Page Not Found'), findsNothing);
    expect(find.textContaining('GoException'), findsNothing);
    expect(find.text('حسابي'), findsWidgets);
    expect(
      container.read(appRouterProvider).state.uri.path,
      '/account',
    );

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/google-callback-account-fix-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });
}
