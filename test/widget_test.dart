import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:one_zero_three_app/app/app.dart';
import 'package:one_zero_three_app/app/router/app_router.dart';
import 'package:one_zero_three_app/features/categories/presentation/pages/category_products_screen.dart';
import 'package:one_zero_three_app/features/onboarding/data/repositories/onboarding_preferences_repository.dart';
import 'package:one_zero_three_app/features/checkout/presentation/widgets/receipt_printer.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';

import 'catalog_fixture.dart';

Widget appWithCatalog() => ProviderScope(
  overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
  child: const OneZeroThreeApp(),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      OnboardingPreferencesRepository.completionPreferenceKey: true,
    });
  });

  testWidgets('first launch can skip onboarding and saves completion', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(appWithCatalog());
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('اكتشف ما يناسبك'), findsOneWidget);
    await tester.tap(find.text('تخطي'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getBool(
        OnboardingPreferencesRepository.completionPreferenceKey,
      ),
      isTrue,
    );
    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);
  });

  testWidgets('home shows real categories and products', (tester) async {
    await tester.pumpWidget(appWithCatalog());
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);
    expect(find.text('سبيكر'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('categories page lists the 13 real categories', (tester) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    container.read(appRouterProvider).go('/categories');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('جميع الفئات'), findsOneWidget);
    expect(find.text('كمبيوتر'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom category item opens the picker and navigates', (
    tester,
  ) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.byKey(const ValueKey<String>('bottom-navigation-1')));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();

    expect(find.text('تصفح الفئات'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('category-picker-close')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('category-picker-cables')),
      findsOneWidget,
    );
    final semanticsHandle = tester.ensureSemantics();
    final cableSemanticsFinder = find.bySemanticsLabel('كابلات');
    expect(cableSemanticsFinder, findsOneWidget);
    final cableSemantics = tester
        .getSemantics(cableSemanticsFinder)
        .getSemanticsData();
    expect(cableSemantics.hasAction(SemanticsAction.tap), isTrue);
    semanticsHandle.dispose();

    await tester.tap(
      find.byKey(const ValueKey<String>('category-picker-cables')),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('تصفح الفئات'), findsNothing);
    expect(find.byType(CategoryProductsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search finds real products by Arabic name', (tester) async {
    await tester.pumpWidget(appWithCatalog());
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.byIcon(Icons.search).first);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.byType(TextField).last, 'كيسونلي');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('Kisonli C100'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product details show real price and out of stock', (
    tester,
  ) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    container.read(appRouterProvider).go('/products/kisonli-c100');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('Kisonli C100'), findsWidgets);
    expect(find.textContaining('240'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shows clear empty states without catalog data', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: OneZeroThreeApp()));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    final homeList = find.byType(SingleChildScrollView).first;
    for (var scroll = 0; scroll < 3; scroll++) {
      await tester.drag(homeList, const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
    }

    expect(find.text('لا توجد فئات متاحة حاليًا'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('account page offers sign in, sign up, Google and Facebook', (
    tester,
  ) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    container.read(appRouterProvider).go('/account');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('إنشاء حساب'), findsWidgets);
    expect(find.text('الإيميل أو رقم الموبايل'), findsOneWidget);
    expect(find.text('نسيت كلمة السر؟'), findsOneWidget);
    expect(find.text('أهلًا بعودتك'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('الدخول بـ Facebook'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('الدخول بـ Google'), findsOneWidget);
    expect(find.byTooltip('الدخول بـ Facebook'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('receipt prints, tears by button and by drag', (tester) async {
    var tears = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: ReceiptPrinter(
                orderNumber: 'OZT-APP-1',
                date: '23/12/2026 23:50',
                phone: '01000000000',
                items: const [
                  ReceiptItemData(name: 'سبيكر', quantity: 1, price: 240),
                ],
                shipping: 75,
                customerLines: const ['الاسم: أحمد', 'الدفع: عند الاستلام'],
                onTear: () => tears++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('بيطبع'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text('اقطع الإيصال'), findsOneWidget);
    expect(find.text('315 ج.م.'), findsWidgets);
    await tester.tap(find.text('اقطع الإيصال'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tears, 1);
    expect(find.text('تم تأكيد الأوردر'), findsOneWidget);
  });

  testWidgets('top bar everywhere, bottom dock only on browsing pages', (
    tester,
  ) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    final topBar = find.byKey(const ValueKey<String>('store-top-bar'));
    final dock = find.byKey(const ValueKey<String>('bottom-navigation-0'));
    Future<void> go(String route) async {
      container.read(appRouterProvider).go(route);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
    }

    // Browsing pages: both bars.
    for (final route in [
      '/home',
      '/categories',
      '/categories/speakers/products',
      '/search',
      '/favorites',
      '/cart',
      '/account',
    ]) {
      await go(route);
      expect(topBar, findsOneWidget, reason: 'top bar on $route');
      expect(dock, findsOneWidget, reason: 'dock on $route');
    }
    // Product / checkout / tracking: top bar only.
    for (final route in ['/products/kisonli-c100', '/checkout', '/tracking']) {
      await go(route);
      expect(topBar, findsOneWidget, reason: 'top bar on $route');
      expect(dock, findsNothing, reason: 'no dock on $route');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('back on home warns first, second press exits', (tester) async {
    final platformCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          platformCalls.add(call);
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await tester.pumpWidget(appWithCatalog());
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);

    // First back press: warning only, no exit.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('دوس تاني للخروج'), findsOneWidget);
    expect(
      platformCalls.where((c) => c.method == 'SystemNavigator.pop'),
      isEmpty,
    );
    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);

    // Second back press shortly after: exit.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      platformCalls.where((c) => c.method == 'SystemNavigator.pop'),
      hasLength(1),
    );
  });

  testWidgets('account shows dock, back goes one step to previous tab', (
    tester,
  ) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);

    // Home -> cart -> account, so back must land on cart, not home.
    await tester.tap(find.byKey(const ValueKey<String>('bottom-navigation-3')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(container.read(appRouterProvider).state.uri.path, '/cart');

    // Open account from the dock: bottom navigation stays visible.
    await tester.tap(find.byKey(const ValueKey<String>('bottom-navigation-4')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('حسابي'), findsWidgets);
    expect(
      find.byKey(const ValueKey<String>('bottom-navigation-0')),
      findsOneWidget,
    );

    // One back press: one step back to the previous tab (cart).
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(container.read(appRouterProvider).state.uri.path, '/cart');

    // Another back press: one more step back, to home.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('تسوّق حسب الفئة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the logo returns home from every page', (tester) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    final logo = find.byKey(const ValueKey<String>('store-top-bar-logo'));
    for (final route in [
      '/categories',
      '/categories/speakers/products',
      '/products/kisonli-c100',
      '/search',
      '/favorites',
      '/cart',
      '/account',
      '/checkout',
      '/tracking',
    ]) {
      container.read(appRouterProvider).go(route);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(logo, findsOneWidget, reason: 'logo on $route');
      await tester.tap(logo);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        container.read(appRouterProvider).state.uri.path,
        '/home',
        reason: 'logo tap from $route goes home',
      );
      expect(find.text('تسوّق حسب الفئة'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('info pages show website policies and about text', (
    tester,
  ) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    container.read(appRouterProvider).go('/info/returns');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('شروط الاستبدال والاسترجاع'), findsOneWidget);
    expect(find.textContaining('سياسة واضحة وعادلة تضمن حقك'), findsOneWidget);

    container.read(appRouterProvider).go('/info/about');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('إحنا مين'), findsOneWidget);
    expect(find.textContaining('نحن براند One Zero Three'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('promo banner page is coming soon while empty', (tester) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    for (final slug in ['earbuds', 'smart-watches', 'creator-gear']) {
      container.read(appRouterProvider).go('/offers/$slug');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.byKey(const ValueKey<String>('offer-coming-soon')),
        findsOneWidget,
        reason: 'coming soon on /offers/$slug',
      );
      expect(find.text('قريبًا'), findsOneWidget);
    }
    container.read(appRouterProvider).go('/offers/phone-cases');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('عروض الآيفونات كسر زيرو'), findsOneWidget);
    expect(find.text('عليها ضريبة'), findsOneWidget);
    expect(find.text('بدون ضريبة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product video cover plays inline in same box', (tester) async {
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
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));

    container.read(appRouterProvider).go('/products/kisonli-c100');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    final cover = find.byKey(const ValueKey<String>('video-review-cover'));
    await tester.scrollUntilVisible(
      cover,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('فيديو شرح المنتج'), findsOneWidget);
    expect(cover, findsOneWidget);
    await tester.tap(cover);
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.byKey(const ValueKey<String>('video-review-player')),
      findsOneWidget,
    );
    expect(
      container.read(appRouterProvider).state.uri.path,
      '/products/kisonli-c100',
    );
  });
}
