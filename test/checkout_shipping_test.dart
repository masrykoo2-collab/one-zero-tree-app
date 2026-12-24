import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/core/config/app_config.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/account/data/egypt_locations.dart';
import 'package:one_zero_three_app/features/cart/application/cart_provider.dart';
import 'package:one_zero_three_app/features/checkout/presentation/pages/checkout_screen.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';
import 'package:one_zero_three_app/features/products/data/repositories/supabase_catalog_repository.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product.dart';
import 'package:one_zero_three_app/shared/widgets/primary_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _normalizedText(WidgetTester tester) {
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  final buffer = StringBuffer();
  for (final widget in tester.widgetList<Text>(find.byType(Text))) {
    buffer.writeln(widget.data ?? widget.textSpan?.toPlainText() ?? '');
  }
  var text = buffer.toString().replaceAll('٬', ',');
  for (var i = 0; i < arabicDigits.length; i++) {
    text = text.replaceAll(arabicDigits[i], '$i');
  }
  return text;
}

Future<ProviderContainer> _pumpCheckout(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});

  const product = Product(
    id: 'checkout-shipping-product',
    categoryId: 'test',
    nameAr: 'منتج اختبار الشحن',
    nameEn: 'Shipping test product',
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
        home: const CheckoutScreen(),
      ),
    ),
  );
  await tester.pump();
  return container;
}

void main() {
  group('RN Express shipping policy', () {
    void expectQuote(
      String governorate,
      String area,
      int feeEgp,
      int? deliveryHours,
    ) {
      final quote = AppConfig.shippingQuoteFor(
        governorate: governorate,
        area: area,
      );
      expect(quote, isNotNull, reason: '$governorate - $area');
      expect(quote!.feeEgp, feeEgp, reason: '$governorate - $area');
      expect(
        quote.deliveryHours,
        deliveryHours,
        reason: '$governorate - $area',
      );
      expect(quote.feeEgp, greaterThan(0), reason: 'no free shipping');
    }

    // القوائم الأربع منسوخة حرفيًا من السيرفر
    // (wan-zero-three-vontex/src/lib/commerce/shipping.ts و0015):
    // سياسة الإدخال هناك بترفض الطلب لو السعر اختلف.
    const serverCairoCenter = {
      'مدينة نصر',
      'مصر الجديدة',
      'المعادي',
      'شبرا',
      'السيدة زينب',
      'الجمالية',
      'الدرب الأحمر',
      'الخليفة',
      'المقطم',
      'البساتين',
      'دار السلام',
      'عين شمس',
      'المطرية',
      'الزيتون',
      'حدائق القبة',
      'الوايلي',
      'باب الشعرية',
      'الأزبكية',
      'عابدين',
      'قصر النيل',
      'الزمالك',
      'بولاق',
      'روض الفرج',
      'الساحل',
      'الشرابية',
      'الزاوية الحمراء',
      'النزهة',
      'منشأة ناصر',
      'وسط البلد',
    };
    const serverCairoOutskirts = {
      'حلوان',
      'المرج',
      'السلام أول',
      'السلام ثان',
      'التجمع الأول',
      'التجمع الخامس',
      'القطامية',
      'مدينة بدر',
      'الشروق',
      'العاصمة الإدارية',
      '15 مايو',
      'التبين',
    };
    const serverGizaCenter = {
      'الجيزة',
      'الدقي',
      'المهندسين',
      'العجوزة',
      'إمبابة',
      'الوراق',
      'بولاق الدكرور',
      'العمرانية',
      'الطالبية',
      'الهرم',
      'فيصل',
      'بشتيل',
      'أرض اللواء',
      'المنيب',
    };
    const serverGizaOutskirts = {
      'حدائق الأهرام',
      'الشيخ زايد',
      '6 أكتوبر',
      'حدائق أكتوبر',
      'كرداسة',
      'أبو النمرس',
      'الحوامدية',
      'البدرشين',
      'العياط',
      'الصف',
      'أطفيح',
      'منشأة القناطر',
      'أوسيم',
      'سقارة',
    };

    test('Cairo/Giza lists match the server exactly, area by area', () {
      expect(AppConfig.centerCairoAreas, serverCairoCenter);
      expect(AppConfig.outskirtsCairoAreas, serverCairoOutskirts);
      expect(AppConfig.centerGizaAreas, serverGizaCenter);
      expect(AppConfig.outskirtsGizaAreas, serverGizaOutskirts);
      for (final area in serverCairoCenter) {
        expectQuote('القاهرة', area, 70, 48);
        expect(
          EgyptLocations.areasOf('القاهرة'),
          contains(area),
          reason: 'Cairo picker must offer server name: $area',
        );
      }
      for (final area in serverCairoOutskirts) {
        expectQuote('القاهرة', area, 75, 48);
        expect(
          EgyptLocations.areasOf('القاهرة'),
          contains(area),
          reason: 'Cairo picker must offer server name: $area',
        );
      }
      for (final area in serverGizaCenter) {
        expectQuote('الجيزة', area, 70, 48);
        expect(
          EgyptLocations.areasOf('الجيزة'),
          contains(area),
          reason: 'Giza picker must offer server name: $area',
        );
      }
      for (final area in serverGizaOutskirts) {
        expectQuote('الجيزة', area, 80, 48);
        expect(
          EgyptLocations.areasOf('الجيزة'),
          contains(area),
          reason: 'Giza picker must offer server name: $area',
        );
      }
    });

    test('non-center Cairo/Giza areas fall back to outskirts like server', () {
      // كانت وسط في التطبيق والسيرفر أطراف.
      for (final area in [
        'الموسكي',
        'مصر القديمة',
        'المنيل',
        'العباسية',
        'غمرة',
        'الظاهر',
        'القلعة',
        'جاردن سيتي',
        'الكوربة',
        'هليوبوليس',
        'شيراتون',
        'النزهة الجديدة',
      ]) {
        expectQuote('القاهرة', area, 75, 48);
      }
      for (final area in ['ساقية مكي', 'بين السرايات']) {
        expectQuote('الجيزة', area, 80, 48);
      }
      // أي اسم غير وسط — حتى غير المصنف و«أخرى» — أطراف، مش null.
      expectQuote('القاهرة', 'أخرى', 75, 48);
      expectQuote('الجيزة', 'أخرى', 80, 48);
      expectQuote('القاهرة', 'منطقة غير مصنفة', 75, 48);
      expectQuote('الجيزة', 'منطقة غير مصنفة', 80, 48);
    });

    test('every picker Cairo/Giza area prices like the server', () {
      for (final area in EgyptLocations.areasOf('القاهرة')) {
        expectQuote(
          'القاهرة',
          area,
          serverCairoCenter.contains(area) ? 70 : 75,
          48,
        );
      }
      for (final area in EgyptLocations.areasOf('الجيزة')) {
        expectQuote(
          'الجيزة',
          area,
          serverGizaCenter.contains(area) ? 70 : 80,
          48,
        );
      }
    });

    test('governorate prices and delivery times', () {
      expectQuote('الإسكندرية', 'سموحة', 95, 48);
      expectQuote('القليوبية', 'بنها', 95, 48);
      expectQuote('الدقهلية', 'المنصورة', 95, 48);
      expectQuote('الغربية', 'طنطا', 95, 48);
      expectQuote('الشرقية', 'الزقازيق', 95, 48);
      expectQuote('البحيرة', 'دمنهور', 95, 48);
      expectQuote('كفر الشيخ', 'كفر الشيخ', 95, 48);
      expectQuote('المنوفية', 'شبين الكوم', 95, 48);

      expectQuote('السويس', 'السويس', 100, 48);
      expectQuote('الإسماعيلية', 'الإسماعيلية', 100, 48);
      expectQuote('بورسعيد', 'حي الشرق', 100, 48);
      expectQuote('دمياط', 'دمياط', 100, 48);

      expectQuote('الفيوم', 'الفيوم', 110, 72);
      expectQuote('بني سويف', 'بني سويف', 110, 72);
      expectQuote('المنيا', 'المنيا', 110, 72);

      expectQuote('أسيوط', 'أسيوط', 115, 72);
      expectQuote('سوهاج', 'سوهاج', 115, 72);
      expectQuote('قنا', 'قنا', 115, 72);
      expectQuote('الأقصر', 'الأقصر', 115, 72);
      expectQuote('أسوان', 'أسوان', 115, 72);

      expectQuote('البحر الأحمر', 'سفاجا', 160, 96);
      expectQuote('جنوب سيناء', 'شرم الشيخ', 160, 96);
    });

    test('Ain Sokhna and Hurghada area prices win over governorate', () {
      expect(EgyptLocations.areasOf('السويس'), contains('العين السخنة'));
      expectQuote('السويس', 'العين السخنة', 160, 96);
      expectQuote('البحر الأحمر', 'الغردقة', 160, 96);
    });

    test('North Sinai, New Valley and Matrouh are 150 with no duration', () {
      expectQuote('شمال سيناء', 'العريش', 150, null);
      expectQuote('الوادي الجديد', 'الخارجة', 150, null);
      expectQuote('مطروح', 'مرسى مطروح', 150, null);
      expect(AppConfig.shippingQuoteFor(), isNull);
      expect(AppConfig.shippingQuoteFor(governorate: 'القاهرة'), isNull);
    });
  });

  testWidgets(
    'checkout shows RN Express fee and delivery time on location selection',
    (tester) async {
      await _pumpCheckout(tester);

      expect(
        find.text('اختار المحافظة والمنطقة عشان تظهر مصاريف الشحن هنا'),
        findsOneWidget,
      );
      expect(find.text('العنوان بالتفصيل'), findsOneWidget);
      expect(find.text('ملحوظة للمندوب (اختياري)'), findsOneWidget);
      expect(
        find.text('مثال: كلمني قبل ما توصل، أو رقم تاني للتواصل'),
        findsOneWidget,
      );
      final detailedBefore = tester.widget<TextFormField>(
        find.byKey(const Key('checkout-detailed-address')),
      );
      expect(detailedBefore.enabled, isFalse);

      await tester.tap(find.byKey(const Key('checkout-governorate')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('القاهرة').last);
      await tester.pumpAndSettle();
      expect(
        find.text('اختار المنطقة في القاهرة عشان تظهر مصاريف الشحن هنا'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('checkout-area')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مدينة نصر').last);
      await tester.pumpAndSettle();

      final noticeText = _normalizedText(tester);
      expect(noticeText, contains('مصاريف الشحن إلى القاهرة'));
      expect(noticeText, contains('مدينة نصر: 70'));
      expect(noticeText, contains('مدة التسليم المتوقعة خلال 48 ساعة'));
      expect(noticeText, isNot(contains('كيلو')));
      expect(noticeText, isNot(contains('مجاني')));
      final detailedAfter = tester.widget<TextFormField>(
        find.byKey(const Key('checkout-detailed-address')),
      );
      expect(detailedAfter.enabled, isTrue);

      await tester.enterText(
        find.byKey(const Key('checkout-detailed-address')),
        'شارع مصطفى النحاس، عمارة 5، شقة 12',
      );
      await tester.enterText(
        find.byKey(const Key('checkout-courier-note')),
        'كلمني قبل ما توصل',
      );
      await tester.scrollUntilVisible(
        find.text('الإجمالي النهائي'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final text = _normalizedText(tester);
      expect(text, contains('الشحن إلى القاهرة - مدينة نصر'));
      expect(text, contains('3,070'));
      expect(text, isNot(contains('مجاني')));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Matrouh shipping is 150 with no invented duration', (
    tester,
  ) async {
    await _pumpCheckout(tester);

    await tester.tap(find.byKey(const Key('checkout-governorate')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('مطروح'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('مطروح').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checkout-area')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مرسى مطروح').last);
    await tester.pumpAndSettle();

    final text = _normalizedText(tester);
    expect(text, contains('مصاريف الشحن إلى مطروح - مرسى مطروح: 150'));
    expect(text, contains('مدة التسليم هيتم تأكيدها مع الطلب'));
    expect(text, isNot(contains('كيلو')));
    final submit = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(submit.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
