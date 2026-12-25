import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/features/wallet/presentation/wallet_widgets.dart';
import 'package:one_zero_three_app/shared/widgets/product_price.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product.dart';
import 'package:one_zero_three_app/shared/widgets/product_card.dart';

Future<void> _loadFonts() async {
  final arabic = FontLoader('IBM Plex Sans Arabic');
  for (final w in ['Regular','Medium','SemiBold','Bold']) {
    arabic.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$w.ttf'));
  }
  await arabic.load();
  final f = File('${Platform.environment['HOME']}/workspace/tools/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (f.existsSync()) { final b=f.readAsBytesSync(); final i=FontLoader('MaterialIcons');
    i.addFont(Future.value(ByteData.view(b.buffer))); await i.load(); }
}
Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.lightTheme(languageCode: 'ar'),
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  setUpAll(_loadFonts);
  testWidgets('wallet off hides discount, on shows it', (tester) async {
    await tester.pumpWidget(_wrap(WalletCheckoutCard(
      isSignedIn: true, balanceEgp: 50, grandTotalEgp: 82095,
      useWallet: false, onChanged: (_) {})));
    expect(find.textContaining('خصم المحفظة'), findsNothing);
    expect(find.textContaining('82045'), findsNothing);
    expect(find.text('مقفول'), findsOneWidget);
    await tester.pumpWidget(_wrap(WalletCheckoutCard(
      isSignedIn: true, balanceEgp: 50, grandTotalEgp: 82095,
      useWallet: true, onChanged: (_) {})));
    expect(find.textContaining('خصم المحفظة'), findsWidgets);
    expect(find.text('مفعّل'), findsOneWidget);
  });

  testWidgets('price and currency one line + screenshot', (tester) async {
    tester.view.physicalSize = const Size(780, 1400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(Column(children: [
      WalletCheckoutCard(isSignedIn: true, balanceEgp: 50,
        grandTotalEgp: 82095, useWallet: false, onChanged: (_) {}),
      WalletCheckoutCard(isSignedIn: true, balanceEgp: 50,
        grandTotalEgp: 82095, useWallet: true, onChanged: (_) {}),
      const ProductPrice(amount: 82000, emphasized: true),
    ])));
    await tester.pumpAndSettle();
    final priceY = tester.getCenter(find.textContaining('82').last).dy;
    final currencyY = tester.getCenter(find.textContaining('ج.م').last).dy;
    expect((priceY - currencyY).abs(), lessThan(12));
    await expectLater(find.byType(Scaffold),
      matchesGoldenFile('screenshots/checkout-wallet-fix.png'));
  });

  testWidgets('product card screenshot out of stock', (tester) async {
    tester.view.physicalSize = const Size(720, 1100);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    const product = Product(id:'used-01', categoryId:'phone-cases',
      nameAr:'iPhone 17 Pro Max 256GB — بطارية 96%', nameEn:'iPhone 17 Pro Max',
      brandAr:'Apple', brandEn:'Apple', descriptionAr:'', descriptionEn:'',
      price:82000, inStock:false);
    await tester.pumpWidget(_wrap(SizedBox(width:180, height:340,
      child: ProductCard(product:product, onTap:(){}, onAdd:(){}))));
    await tester.pumpAndSettle();
    expect(find.text('نفد'), findsOneWidget);
    await expectLater(find.byType(Scaffold),
      matchesGoldenFile('screenshots/product-card-fix.png'));
  });
}
