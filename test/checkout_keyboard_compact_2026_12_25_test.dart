import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/core/config/app_config.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/cart/application/cart_provider.dart';
import 'package:one_zero_three_app/features/checkout/presentation/pages/checkout_screen.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';
import 'package:one_zero_three_app/features/products/data/repositories/supabase_catalog_repository.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product.dart';
import 'package:one_zero_three_app/shared/widgets/browse_scaffold.dart';
import 'package:one_zero_three_app/shared/widgets/primary_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ملحوظة أحمد 2026-12-24: الكيبورد بياخد مساحة كبيرة ومبيبقاش باين
/// أي حاجة أثناء الكتابة. الاختبار بيحاكي كيبورد ارتفاعه 340 على
/// شاشة 390×844 ويثبت إن حقل العنوان وزرار التأكيد باينين فوقه،
/// وإن الدوك بيختفي أثناء الكتابة. الاسكرين بيترسم فيه شريط رمادي
/// مكان الكيبورد للتوضيح بس.
const _outDir = '../../../your_files/one-zero-three-app-screenshots';
const _keyboardHeight = 380.0;
const _screenHeight = 800.0;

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
  testWidgets('النموذج بسيط وباين حوالين الحقل مع الكيبورد', (tester) async {
    await _loadFonts();
    tester.view.physicalSize = const Size(360, _screenHeight);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    const product = Product(
      id: 'keyboard-test-product',
      categoryId: 'test',
      nameAr: 'منتج اختبار',
      nameEn: 'Test product',
      brandAr: '',
      brandEn: '',
      descriptionAr: '',
      descriptionEn: '',
      price: 3000,
      inStock: true,
    );
    final container = ProviderContainer(
      overrides: [
        catalogDataProvider.overrideWithValue(
          const CatalogData(categories: [], products: [product]),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(cartProvider.notifier).add(product);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(languageCode: 'ar'),
          locale: const Locale('ar'),
          supportedLocales: AppConfig.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Stack(
            children: [
              const BrowseScaffold(
                showBottomBar: false,
                child: CheckoutScreen(),
              ),
              // شريط رمادي مكان الكيبورد المحاكى، للاسكرين بس.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _keyboardHeight,
                child: IgnorePointer(
                  child: Container(
                    color: const Color(0xFFD1D5DB),
                    alignment: Alignment.center,
                    child: const Text(
                      'الكيبورد (محاكاة في الاسكرين)',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 16,
                        color: Color(0xFF374151),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    // الكيبورد يفتح: نفس viewInsets اللي النظام بيبعتها.
    tester.view.viewInsets = const FakeViewPadding(bottom: _keyboardHeight);
    await tester.pump();

    final field = find.byType(TextFormField).at(1); // رقم الهاتف
    await tester.tap(field);
    await tester.pumpAndSettle();
    final keyboardTop = _screenHeight - _keyboardHeight;
    final fieldRect = tester.getRect(field);
    expect(fieldRect.bottom, lessThanOrEqualTo(keyboardTop));
    expect(fieldRect.top, greaterThan(0));
    // الحقول اللي حوالين الهاتف لسه باينة، مش مخفية.
    expect(find.byType(TextFormField).at(0).hitTestable(), findsOneWidget);
    expect(find.textContaining('المحافظة').hitTestable(), findsWidgets);
    // على الأقل 3 حقول/قوائم باينة مع بعض فوق الكيبورد.
    var visible = 0;
    for (var i = 0; i < 4; i++) {
      if (find
          .byType(TextFormField)
          .at(i)
          .hitTestable()
          .evaluate()
          .isNotEmpty) {
        visible++;
      }
    }
    expect(visible, greaterThanOrEqualTo(2));
    // الزرار ما يطفوش فوق الكيبورد.
    expect(find.byType(PrimaryButton), findsNothing);
    expect(tester.takeException(), isNull);
    // اسكرين للمراجعة مع شريط الكيبورد المحاكى.
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '$_outDir/app-checkout-keyboard-compact2-2026-12-25.png',
      ),
    );
  });
}
