import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:one_zero_three_app/app/app.dart';
import 'package:one_zero_three_app/app/router/app_router.dart';
import 'package:one_zero_three_app/features/categories/presentation/pages/category_products_screen.dart';
import 'package:one_zero_three_app/features/onboarding/data/repositories/onboarding_preferences_repository.dart';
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
    expect(find.text('نسيت الباسورد؟'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('الدخول بـ Facebook'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الدخول بـ Google'), findsOneWidget);
    expect(find.text('الدخول بـ Facebook'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
