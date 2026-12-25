import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';
import 'package:one_zero_three_app/features/products/presentation/pages/product_details_screen.dart';

import 'catalog_fixture.dart';

Future<void> loadFonts() async {
  final a = FontLoader('IBM Plex Sans Arabic');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    a.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$f.ttf'));
  }
  await a.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadFonts();
    HttpOverrides.global = _FakeHttp();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
  });

  testWidgets('test description blocks under video when dashboard empty', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(780, 4200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final catalog = loadCatalogFixture();
    final product = catalog.products.first;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [catalogStateProvider.overrideWith((ref) => catalog)],
        child: MaterialApp(
          theme: AppTheme.lightTheme(languageCode: 'ar'),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: ProductDetailsScreen(productId: product.id),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    // انزل لحد بلوكات الوصف تحت فيديو الشرح
    await tester.scrollUntilVisible(
      find.textContaining('وصف المنتج التاني'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('وصف المنتج (test)'), findsOneWidget);
    expect(find.textContaining('وصف المنتج التاني (test)'), findsOneWidget);
    expect(find.text('TEST'), findsNWidgets(2));
    // صورة test بنفس نسبة كفر الفيديو 16:9
    final banner = tester.getSize(
      find.byKey(const ValueKey('product-description-banner-1')),
    );
    expect(banner.width / banner.height, closeTo(16 / 9, 0.01));
    await expectLater(
      find.byType(ProductDetailsScreen),
      matchesGoldenFile(
        'screenshots/product-description-test-blocks-2026-12-25.png',
      ),
    );
  });
}

class _FakeHttp extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? c) => _Client();
}

class _Client extends Fake implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri u) async => _Req();
  @override
  Future<HttpClientRequest> openUrl(String m, Uri u) async => _Req();
}

class _Req extends Fake implements HttpClientRequest {
  @override
  HttpHeaders get headers => _Headers();
  @override
  Future<HttpClientResponse> close() async => _Res();
}

class _Headers extends Fake implements HttpHeaders {
  @override
  void set(String n, Object v, {bool preserveHeaderCase = false}) {}
  @override
  void add(String n, Object v, {bool preserveHeaderCase = false}) {}
}

class _Res extends Fake implements HttpClientResponse {
  final _bytes = File('test/fixtures/product-card-sample.jpg').readAsBytesSync();
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream.value(_bytes).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}
