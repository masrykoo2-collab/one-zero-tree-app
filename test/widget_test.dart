import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:one_zero_three_app/app/app.dart';
import 'package:one_zero_three_app/app/providers/app_locale_provider.dart';
import 'package:one_zero_three_app/app/router/app_router.dart';
import 'package:one_zero_three_app/core/config/app_config.dart';
import 'package:one_zero_three_app/core/services/whatsapp_service.dart';
import 'package:one_zero_three_app/features/onboarding/data/repositories/onboarding_preferences_repository.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      OnboardingPreferencesRepository.completionPreferenceKey: true,
    });
  });

  testWidgets('first launch can skip onboarding and saves completion', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OneZeroThreeApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(find.text('اكتشف ما يناسبك'), findsOneWidget);
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getBool(
        OnboardingPreferencesRepository.completionPreferenceKey,
      ),
      isTrue,
    );
    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);

    container.read(appRouterProvider).go('/onboarding');
    await tester.pumpAndSettle();
    expect(find.text('اكتشف ما يناسبك'), findsNothing);
    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);
  });

  testWidgets('onboarding advances through all pages and finishes', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const ProviderScope(child: OneZeroThreeApp()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    expect(find.text('اكتشف ما يناسبك'), findsOneWidget);

    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    expect(find.text('تعرّف على التفاصيل'), findsOneWidget);

    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    expect(find.text('نظّم اختياراتك'), findsOneWidget);

    await tester.tap(find.text('ابدأ التصفح'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getBool(
        OnboardingPreferencesRepository.completionPreferenceKey,
      ),
      isTrue,
    );
    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('restores English before displaying onboarding', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'app_locale': 'en'});

    await tester.pumpWidget(const ProviderScope(child: OneZeroThreeApp()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(find.text('Explore what fits you'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Directionality &&
            widget.textDirection == TextDirection.ltr,
      ),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('starts Arabic RTL and switches the app to English LTR', (
    WidgetTester tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OneZeroThreeApp(),
      ),
    );

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.locale, AppConfig.defaultLocale);
    expect(find.text('وان زيرو ثري'), findsOneWidget);
    expect(materialApp.theme!.useMaterial3, isTrue);
    expect(
      materialApp.theme!.textTheme.bodyMedium!.fontFamily,
      'IBM Plex Sans Arabic',
    );
    expect(
      materialApp.supportedLocales,
      containsAll(AppConfig.supportedLocales),
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Directionality &&
            widget.textDirection == TextDirection.rtl,
      ),
      findsWidgets,
    );

    await container
        .read(appLocaleProvider.notifier)
        .setLocale(const Locale('en'));
    await tester.pumpAndSettle();

    final updatedApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(updatedApp.locale, const Locale('en'));
    expect(find.text('One Zero Three — best price in Egypt'), findsOneWidget);
    expect(updatedApp.theme!.textTheme.bodyMedium!.fontFamily, 'Geist Sans');
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Directionality &&
            widget.textDirection == TextDirection.ltr,
      ),
      findsWidgets,
    );
  });

  testWidgets('navigates to a product and updates the cart', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: OneZeroThreeApp()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('الفئات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('الصوت والميكروفونات').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('طقم ميكروفون لاسلكي تجريبي').first);
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل المنتج'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsWidgets);

    await tester.tap(find.text('أضف إلى السلة').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('السلة').last);
    await tester.pumpAndSettle();
    expect(find.text('طقم ميكروفون لاسلكي تجريبي'), findsOneWidget);
    expect(find.text('2'), findsWidgets);

    await tester.tap(find.byIcon(Icons.remove).first);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsWidgets);
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsWidgets);

    await tester.tap(find.text('حسابي').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('المفضلة').last);
    await tester.pumpAndSettle();
    expect(find.text('طقم ميكروفون لاسلكي تجريبي'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('السلة').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('متابعة الطلب').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إرسال الطلب عبر واتساب').last);
    await tester.pumpAndSettle();
    expect(find.text('هذا الحقل مطلوب'), findsWidgets);
    expect(
      (await SharedPreferences.getInstance()).getString(
        'last_demo_order_draft',
      ),
      isNull,
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test Guest');
    await tester.enterText(fields.at(1), '1234567');
    await tester.enterText(fields.at(2), 'Test address');
    await tester.ensureVisible(find.text('إرسال الطلب عبر واتساب').last);
    await tester.tap(find.text('إرسال الطلب عبر واتساب').last);
    await tester.pumpAndSettle();

    expect(
      (await SharedPreferences.getInstance()).getString(
        'last_demo_order_draft',
      ),
      isNotNull,
    );
    if (!WhatsAppService.isConfigured) {
      expect(find.textContaining('حُفظ الطلب محليًا'), findsOneWidget);
      expect(find.textContaining('رقم واتساب المتجر غير مهيأ'), findsOneWidget);
    }

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('حذف'));
    await tester.pumpAndSettle();
    expect(find.text('سلتك فارغة'), findsOneWidget);
  });

  testWidgets('search filters the local catalog', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: OneZeroThreeApp()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.search).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'ميكروفون');
    await tester.pumpAndSettle();

    expect(find.text('طقم ميكروفون لاسلكي تجريبي'), findsOneWidget);
    expect(find.text('حامل هاتف تجريبي'), findsNothing);
  });

  testWidgets('home quick add updates the cart from a product card', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: OneZeroThreeApp()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    final homeList = find.byType(ListView).first;
    await tester.drag(homeList, const Offset(0, -600));
    await tester.drag(homeList, const Offset(0, -240));
    await tester.pumpAndSettle();
    final addButton = find.byKey(
      const ValueKey<String>('home-add-demo-wireless-mic'),
    );
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('تمت الإضافة إلى السلة'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shows clear empty states without catalog data', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWithValue(const []),
          productsProvider.overrideWithValue(const []),
        ],
        child: const OneZeroThreeApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    final homeList = find.byType(ListView).first;
    for (var scroll = 0; scroll < 3; scroll++) {
      await tester.drag(homeList, const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    expect(find.text('لا توجد فئات متاحة حاليًا'), findsOneWidget);
    expect(find.text('لا توجد منتجات للعرض حاليًا'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tracking remains explicit when no backend is configured', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: OneZeroThreeApp()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حسابي').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلباتي').last);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'DEMO-ORDER');
    await tester.enterText(fields.at(1), '1234567');
    await tester.tap(find.text('تتبع').last);
    await tester.pumpAndSettle();

    expect(find.text('خدمة تتبع الطلبات غير مربوطة بعد.'), findsOneWidget);
    expect(find.text('تم استلام الطلب'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English screens remain responsive in LTR', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: OneZeroThreeApp()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حسابي').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('اللغة').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Directionality &&
            widget.textDirection == TextDirection.ltr,
      ),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categories').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Audio & microphones').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo wireless microphone kit').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('store browsing screens fit multiple mobile and tablet sizes', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const viewports = [
      Size(320, 800),
      Size(360, 800),
      Size(393, 852),
      Size(441, 760),
      Size(768, 1024),
      Size(1024, 768),
    ];

    for (final viewport in viewports) {
      tester.view.physicalSize = viewport;
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(viewport.width),
          child: const OneZeroThreeApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'home at $viewport');

      final homeList = find.byType(ListView).first;
      for (var scroll = 0; scroll < 3; scroll++) {
        await tester.drag(homeList, const Offset(0, -600));
        await tester.pumpAndSettle();
      }
      expect(
        tester.takeException(),
        isNull,
        reason: 'home footer at $viewport',
      );

      await tester.tap(find.text('الفئات').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'categories at $viewport');

      await tester.tap(find.text('الصوت والميكروفونات').first);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'category products at $viewport',
      );

      await tester.tap(find.text('طقم ميكروفون لاسلكي تجريبي').first);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'product details at $viewport',
      );
    }
  });
}
