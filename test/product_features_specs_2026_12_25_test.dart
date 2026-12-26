import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';
import 'package:one_zero_three_app/features/products/data/repositories/supabase_catalog_repository.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product_content.dart';
import 'package:one_zero_three_app/features/products/presentation/pages/product_details_screen.dart';

import 'catalog_fixture.dart';

Future<void> loadFonts() async {
  final a = FontLoader('IBM Plex Sans Arabic');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    a.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$f.ttf'));
  }
  await a.load();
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

const _featuresBody =
    'هاب 7 في 1 بهيكل معدن متين: منفذ HDMI بدقة 4K، وشحن سريع لحد 100W، '
    'ونقل بيانات بسرعة 5Gbps، وبيشتغل على طول من غير تعريفات.';
const _specificationsBody =
    'المنافذ: HDMI 4K @ 60Hz، وUSB-C للشحن 100W، وUSB-A لنقل البيانات '
    '5Gbps. الخامة: معدن. التوافق: لابتوب وتابلت بمنفذ USB-C.';

CatalogData _catalogWithBlocks(List<ProductDescriptionBlock> blocks) {
  final base = loadCatalogFixture();
  final product = base.products.first;
  return CatalogData(
    categories: base.categories,
    products: base.products,
    descriptionBlocks: {product.id: blocks},
  );
}

Future<void> _pumpProduct(WidgetTester tester, CatalogData catalog) async {
  tester.view.physicalSize = const Size(780, 5000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [catalogStateProvider.overrideWith((ref) => catalog)],
      child: MaterialApp(
        theme: AppTheme.lightTheme(languageCode: 'ar'),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: ProductDetailsScreen(productId: catalog.products.first.id),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 2));
  // فك تشفير الصور بيحصل برّه الـfake async، فاستنى وقت حقيقي
  // عشان صور الجاليري وبلوكات المميزات/المواصفات تظهر في الاسكرين.
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
  await tester.pump(const Duration(milliseconds: 500));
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

  testWidgets(
    'sort1 المميزات, sort2 المواصفات, sort3 الاستخدامات, full-width designs',
    (tester) async {
      // الترتيب في القائمة معكوس قصدًا: العرض لازم يبقى sort1 ثم
      // sort2 ثم sort3 (الاستخدامات).
      final catalog = _catalogWithBlocks(const [
        ProductDescriptionBlock(
          sortOrder: 2,
          bodyAr: _specificationsBody,
          imageUrl: 'https://images.example.com/product-specifications.jpg',
        ),
        ProductDescriptionBlock(
          sortOrder: 3,
          bodyAr: 'يستخدم في البيت والمكتب والرحلات.',
          imageUrl: 'https://images.example.com/product-extra.jpg',
        ),
        ProductDescriptionBlock(
          sortOrder: 1,
          bodyAr: _featuresBody,
          imageUrl: 'https://images.example.com/product-features.jpg',
        ),
      ]);
      await _pumpProduct(tester, catalog);

      // الوصف الأساسي فوق زي ما هو، وبعده كفر/فيديو الشرح،
      // وبعده المميزات ثم المواصفات.
      final descriptionY = tester.getTopLeft(find.text('الوصف')).dy;
      final videoY = tester
          .getTopLeft(find.byKey(const ValueKey('video-review-box')))
          .dy;
      final featuresY = tester.getTopLeft(find.text('المميزات')).dy;
      final specificationsY = tester.getTopLeft(find.text('المواصفات')).dy;
      expect(descriptionY, lessThan(videoY));
      expect(videoY, lessThan(featuresY));
      expect(featuresY, lessThan(specificationsY));

      expect(find.text(_featuresBody), findsOneWidget);
      expect(find.text(_specificationsBody), findsOneWidget);
      expect(find.text('الاستخدامات'), findsOneWidget);
      expect(find.text('يستخدم في البيت والمكتب والرحلات.'), findsOneWidget);
      expect(find.text('TEST'), findsNothing);

      // كل تصميم بعرض الشاشة الكامل (390) كامل من غير قص:
      // الصورة التجريبية مربعة فارتفاعها قد عرضها بالظبط.
      for (final sortOrder in [1, 2, 3]) {
        final banner = tester.getSize(
          find.descendant(
            of: find.byKey(ValueKey('product-description-banner-$sortOrder')),
            matching: find.byType(Image),
          ),
        );
        expect(banner.width, closeTo(390, 0.01));
        expect(banner.height, closeTo(390, 0.01));
      }

      await tester.scrollUntilVisible(
        find.text('المواصفات'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 500));
      await expectLater(
        find.byType(ProductDetailsScreen),
        matchesGoldenFile('screenshots/app-features-specs-2026-12-25.png'),
      );
      // مؤقّت تنظيف كاش الصور (10 ثواني) لازم يخلص قبل نهاية التيست.
      await tester.pump(const Duration(seconds: 15));
    },
  );

  testWidgets('empty dashboard blocks show real defaults, no TEST', (
    tester,
  ) async {
    final catalog = _catalogWithBlocks(const [
      ProductDescriptionBlock(sortOrder: 1),
      ProductDescriptionBlock(sortOrder: 2, bodyAr: '   '),
    ]);
    await _pumpProduct(tester, catalog);

    // الوصف الأساسي والفيديو موجودين، والبلوكات الفاضية مختفية
    // تمامًا: لا عناوين ولا صور ولا placeholder.
    expect(find.text('الوصف'), findsOneWidget);
    expect(find.byKey(const ValueKey('video-review-box')), findsOneWidget);
    expect(find.text('المميزات'), findsOneWidget);
    expect(find.text('المواصفات'), findsWidgets);
    expect(find.text('TEST'), findsNothing);
    expect(
      find.byKey(const ValueKey('product-description-block-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('product-description-block-2')),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 15));
  });
}

class _FakeHttp extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? c) => _Client();
}

class _Client extends Fake implements HttpClient {
  // NetworkImage بيضبط autoUncompress قبل الطلب؛ من غير الـsetter
  // ده كل صور Image.network بتقع في الـerror placeholder.
  @override
  set autoUncompress(bool value) {}

  @override
  Future<HttpClientRequest> getUrl(Uri u) async => _Req();
  @override
  Future<HttpClientRequest> openUrl(String m, Uri u) async => _Req();
  @override
  void close({bool force = false}) {}
}

class _Req extends Fake implements HttpClientRequest {
  @override
  HttpHeaders get headers => _Headers();
  @override
  set followRedirects(bool value) {}
  @override
  set maxRedirects(int value) {}
  @override
  set contentLength(int value) {}
  @override
  set persistentConnection(bool value) {}
  @override
  set bufferOutput(bool value) {}
  @override
  Future<void> addStream(Stream<List<int>> stream) => stream.drain<void>();
  @override
  void add(List<int> data) {}
  @override
  void write(Object? object) {}
  @override
  Future<HttpClientResponse> close() async => _Res();
}

class _Headers extends Fake implements HttpHeaders {
  @override
  void set(String n, Object v, {bool preserveHeaderCase = false}) {}
  @override
  void add(String n, Object v, {bool preserveHeaderCase = false}) {}
  @override
  String? value(String name) =>
      name.toLowerCase() == 'content-type' ? 'image/jpeg' : null;
  @override
  List<String>? operator [](String name) =>
      name.toLowerCase() == 'content-type' ? ['image/jpeg'] : null;
  @override
  ContentType? get contentType => ContentType.parse('image/jpeg');
  @override
  void forEach(void Function(String name, List<String> values) action) {
    action('content-type', ['image/jpeg']);
  }
}

class _Res extends Stream<List<int>> implements HttpClientResponse {
  final _bytes = File('test/fixtures/product-card-sample.jpg')
      .readAsBytesSync();
  @override
  int get statusCode => 200;
  @override
  HttpHeaders get headers => _Headers();
  @override
  int get contentLength => _bytes.length;
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => false;
  @override
  String get reasonPhrase => 'OK';
  @override
  List<RedirectInfo> get redirects => const [];
  @override
  HttpConnectionInfo? get connectionInfo => null;
  @override
  X509Certificate? get certificate => null;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.fromIterable([_bytes]).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
