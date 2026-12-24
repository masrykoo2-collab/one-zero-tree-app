import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/app/app.dart';
import 'package:one_zero_three_app/app/router/app_router.dart';
import 'package:one_zero_three_app/core/config/app_config.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';
import 'package:one_zero_three_app/features/products/data/repositories/supabase_catalog_repository.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'catalog_fixture.dart';

Future<void> loadFonts() async {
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

/// سكرينات 2026-12-24 لموافقة أحمد قبل النشر:
/// صفحة الحساب (مسجل، عنوان افتراضي + طلب)، صفحة منتجات
/// (البراندات فوق الفلاتر)، وصفحة منتج بمتغيرات لون.
/// بتتولد بـ --update-goldens وبتتكتب في your_files على طول.
const _outDir = '../../../your_files/one-zero-three-app-screenshots';

String _fakeJwt() {
  String part(Map<String, dynamic> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({
        'sub': 'test-user-1',
        'email': 'ahmed@example.com',
        'role': 'authenticated',
        'aud': 'authenticated',
        'exp': 9999999999,
        'user_metadata': {'full_name': 'أحمد مصري', 'phone': '01094885643', 'governorate': 'القاهرة', 'area': 'مدينة نصر'},
      })}.signature';
}

const _profile = {
  'full_name': 'أحمد مصري',
  'phone': '01094885643',
  'governorate': 'القاهرة',
  'area': 'مدينة نصر',
  'avatar_url': null,
};

const _addresses = [
  {
    'id': 'addr-1',
    'label': 'البيت',
    'full_name': 'أحمد مصري',
    'phone': '01094885643',
    'governorate_code': 'القاهرة',
    'city': 'مدينة نصر',
    'address_line1': 'شارع مصطفى النحاس، عمارة 5، شقة 12',
    'landmark': 'جنب سيتي ستارز',
    'is_default': true,
    'created_at': '2026-12-20T10:00:00Z',
  },
  {
    'id': 'addr-2',
    'label': 'الشغل',
    'full_name': 'أحمد مصري',
    'phone': '01094885643',
    'governorate_code': 'الجيزة',
    'city': 'الدقي',
    'address_line1': 'شارع التحرير، برج 3',
    'landmark': '',
    'is_default': false,
    'created_at': '2026-12-21T10:00:00Z',
  },
];

const _orders = [
  {
    'id': 'order-1',
    'reference_id': 'OZT-APP-20261224',
    'status': 'shipped',
    'subtotal_egp': 240,
    'shipping_egp': 75,
    'total_egp': 315,
    'customer_full_name': 'أحمد مصري',
    'customer_phone': '01094885643',
    'address_line1': 'شارع مصطفى النحاس، عمارة 5، شقة 12',
    'city': 'مدينة نصر',
    'created_at': '2026-12-24T09:00:00Z',
  },
  {
    'id': 'order-2',
    'reference_id': 'OZT-APP-20261220',
    'status': 'delivered',
    'subtotal_egp': 500,
    'shipping_egp': 0,
    'total_egp': 500,
    'customer_full_name': 'أحمد مصري',
    'customer_phone': '01094885643',
    'address_line1': 'شارع مصطفى النحاس، عمارة 5، شقة 12',
    'city': 'مدينة نصر',
    'created_at': '2026-12-20T09:00:00Z',
  },
];

class _FakeHeaders extends Fake implements HttpHeaders {
  _FakeHeaders(this._contentType);

  final String _contentType;

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  String? value(String name) =>
      name.toLowerCase() == 'content-type' ? _contentType : null;

  @override
  List<String>? operator [](String name) =>
      name.toLowerCase() == 'content-type' ? [_contentType] : null;

  @override
  ContentType? get contentType => ContentType.parse(_contentType);

  @override
  void forEach(void Function(String name, List<String> values) action) {
    action('content-type', [_contentType]);
  }
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(
    this._bytes,
    this.statusCode, {
    this.contentType = 'application/json; charset=utf-8',
  });

  final List<int> _bytes;
  final String contentType;

  @override
  final int statusCode;

  @override
  HttpHeaders get headers => _FakeHeaders(contentType);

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
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequest extends Fake implements HttpClientRequest {
  _FakeRequest(this._response);

  final _FakeResponse _response;

  @override
  HttpHeaders get headers => _FakeHeaders('application/json');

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
  Future<HttpClientResponse> close() async => _response;
}

class _FakeHttpClient extends Fake implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final path = url.path;
    Object? body;
    var status = 200;
    if (path.contains('/rest/v1/profiles')) {
      body = _profile;
    } else if (path.contains('/rest/v1/customer_addresses')) {
      body = _addresses;
    } else if (path.contains('/rest/v1/orders')) {
      body = _orders;
    } else if (path.contains('/auth/v1/user')) {
      body = _userJson();
    } else {
      // صور المنتجات: PNG شفافة 1x1 عشان السكرين ما تقفش على تحميل.
      return _FakeRequest(
        _FakeResponse(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAwMCAO+ip1sAAAAASUVORK5CYII=',
          ),
          200,
          contentType: 'image/png',
        ),
      );
    }
    return _FakeRequest(_FakeResponse(utf8.encode(jsonEncode(body)), status));
  }

  @override
  void close({bool force = false}) {}
}

class _FakeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

Map<String, dynamic> _userJson() => {
  'id': 'test-user-1',
  'aud': 'authenticated',
  'role': 'authenticated',
  'email': 'ahmed@example.com',
  'email_confirmed_at': '2026-12-20T10:00:00Z',
  'phone': '',
  'confirmed_at': '2026-12-20T10:00:00Z',
  'last_sign_in_at': '2026-12-24T09:00:00Z',
  'app_metadata': {
    'provider': 'email',
    'providers': ['email'],
  },
  'user_metadata': {
    'full_name': 'أحمد مصري',
    'phone': '01094885643',
    'governorate': 'القاهرة',
    'area': 'مدينة نصر',
  },
  'identities': [],
  'created_at': '2026-12-20T10:00:00Z',
  'updated_at': '2026-12-24T09:00:00Z',
  'is_anonymous': false,
};

Future<void> _pumpApp(
  WidgetTester tester,
  ProviderContainer container,
  String route, {
  Map<String, Object> extraPreferences = const {},
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'app_locale': 'ar',
    'onboarding_completed_v1': true,
    ...extraPreferences,
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const OneZeroThreeApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 1800));
  container.read(appRouterProvider).go(route);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 1200));
  await tester.pump(const Duration(milliseconds: 800));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
    SharedPreferences.setMockInitialValues({
      'app_locale': 'ar',
      'onboarding_completed_v1': true,
    });
    // Supabase deep-link listener (app_links) مالوش تنفيذ في الاختبار.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('com.llfbandit.app_links/events'),
          MockStreamHandler.inline(onListen: (arguments, sink) {}),
        );
    HttpOverrides.global = _FakeHttpOverrides();
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
      ),
    );
    await Supabase.instance.client.auth.recoverSession(
      jsonEncode({
        'access_token': _fakeJwt(),
        'refresh_token': 'test-refresh-token',
        'expires_in': 9999999,
        'token_type': 'bearer',
        'user': _userJson(),
      }),
    );
  });

  testWidgets('screenshot ahmed-19-account-2026-12-24', (tester) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/account');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/ahmed-19-account-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('screenshot ahmed-20-category-products-2026-12-24', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/categories/speakers/products');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/ahmed-20-category-products-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('screenshot ahmed-21-product-variants-2026-12-24', (
    tester,
  ) async {
    // الكتالوج الحي كل منتجاته بمتغير افتراضي واحد، فالسكرين دي
    // بمتغيرات ألوان تجريبية على Kisonli C100 عشان الشكل يبان.
    final fixture = loadCatalogFixture();
    final catalog = CatalogData(
      categories: fixture.categories,
      products: [
        for (final product in fixture.products)
          if (product.id == 'kisonli-c100')
            product.copyWith(
              inStock: true,
              variants: const [
                ProductVariant(
                  id: 'kisonli-c100-black',
                  labelAr: 'أسود',
                  labelEn: 'Black',
                  price: 240,
                  inStock: true,
                  colorHex: '#111111',
                ),
                ProductVariant(
                  id: 'kisonli-c100-white',
                  labelAr: 'أبيض',
                  labelEn: 'White',
                  price: 240,
                  inStock: true,
                  colorHex: '#FFFFFF',
                ),
                ProductVariant(
                  id: 'kisonli-c100-blue',
                  labelAr: 'أزرق',
                  labelEn: 'Blue',
                  price: 260,
                  inStock: false,
                  colorHex: '#2563EB',
                ),
              ],
            )
          else
            product,
      ],
    );
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(catalog)],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/products/kisonli-c100');
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -560),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/ahmed-21-product-variants-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  // إعادة ترتيب صفحات الحساب 2026-12-24: حساب التطبيق،
  // إعدادات التطبيق، طلباتي التطبيق.
  testWidgets('screenshot ahmed-22-account-pages-2026-12-24', (tester) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/account');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/ahmed-22-account-pages-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('screenshot ahmed-23-account-settings-2026-12-24', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/account/settings');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/ahmed-23-account-settings-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('screenshot ahmed-24-my-orders-2026-12-24', (tester) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/tracking');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/ahmed-24-my-orders-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });
  // إتمام الطلب 2026-12-24: العنوان الافتراضي معبّي الحقول،
  // المحافظة/المنطقة مختارين، شحن RN Express لوسط القاهرة 70 ظاهر فورًا مع مدة التسليم، والعنوان
  // بالتفصيل وملحوظة المندوب واضحين.
  testWidgets('screenshot ahmed-25-checkout-shipping-2026-12-24', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(
      tester,
      container,
      '/checkout',
      extraPreferences: const {
        'cart_v1': '[{"productId":"kisonli-c100","quantity":1}]',
      },
    );
    // اللوجو بيتحمل async؛ نستنى تحميله عشان السكرين ثابتة
    // سواء الاختبار اشتغل لوحده أو بعد باقي السكرينات.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pump();
    expect(find.byKey(const Key('checkout-shipping-notice')), findsOneWidget);
    expect(find.text('العنوان بالتفصيل'), findsOneWidget);
    expect(find.text('ملحوظة للمندوب (اختياري)'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/ahmed-25-checkout-shipping-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });
}
