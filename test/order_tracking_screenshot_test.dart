import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/orders/presentation/widgets/order_tracking_card.dart';

/// سكرينشوت حقيقية من مكوّن تتبع الطلب ببيانات تجريبية واضحة،
/// لموافقة أحمد قبل النشر. بتتولد بـ --update-goldens وبتتكتب في
/// your_files على طول.
Future<void> _loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    arabic.addFont(
      rootBundle.load('assets/fonts/IBMPlexSansArabic-$weight.ttf'),
    );
  }
  await arabic.load();
  final iconsFile = File(
    '${Platform.environment['HOME']}/workspace/tools/flutter/bin/cache/'
    'artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconsFile.existsSync()) {
    final bytes = iconsFile.readAsBytesSync();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(Future.value(ByteData.view(bytes.buffer)));
    await icons.load();
  }
}

void main() {
  testWidgets('order tracking screenshot (sample data)', (tester) async {
    await _loadFonts();
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.lightTheme(languageCode: 'ar'),
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'معاينة ببيانات تجريبية',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF525866),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OrderTrackingCard(
                    reference: 'OZT-TEST-001',
                    status: 'shipped',
                    createdAt: DateTime(2026, 12, 24, 10, 30),
                    items: const [
                      OrderTrackingItemData(
                        name: 'سماعة بلوتوث تجريبية',
                        quantity: 1,
                        unitPriceEgp: 450,
                      ),
                      OrderTrackingItemData(
                        name: 'جراب موبايل تجريبي',
                        quantity: 2,
                        unitPriceEgp: 120,
                      ),
                      OrderTrackingItemData(
                        name: 'كابل شحن سريع تجريبي',
                        quantity: 1,
                        unitPriceEgp: 90,
                      ),
                    ],
                    subtotalEgp: 780,
                    shippingEgp: 75,
                    totalEgp: 855,
                    customerName: 'عميل تجريبي',
                    addressLine: 'القاهرة - مدينة نصر',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../your_files/one-zero-three-app-screenshots/'
        'app-order-tracking-apply-2026-12-24.png',
      ),
    );
  });
}
