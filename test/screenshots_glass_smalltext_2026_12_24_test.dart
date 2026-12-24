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
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'catalog_fixture.dart';

/// سكرينات بعد تعديل أحمد 2026-12-24: الكلام التوضيحي بخط صغير
/// وتنسيق نصوص مرتب وفونت عربي واضح، فوق التصميم الزجاجي.
/// رئيسية التطبيق، الرئيسية عند كروت المنتجات، وحساب التطبيق.
/// البيانات تجريبية (نفس أسلوب سكرينات المشروع): كتالوج حقيقي من
/// fixture، وصور الشبكة PNG شفافة 1x1 placeholder، وحساب مسجل وهمي.
/// بتتولد بـ --update-goldens وبتتكتب في your_files على طول.
const _outDir = '../../../your_files/one-zero-three-app-screenshots';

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

const _profile = {
  'full_name': 'أحمد مصري',
  'phone': '01094885643',
  'governorate': 'القاهرة',
  'area': 'مدينة نصر',
  'avatar_url': null,
};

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
    if (path.contains('/rest/v1/profiles')) {
      return _FakeRequest(
        _FakeResponse(utf8.encode(jsonEncode(_profile)), 200),
      );
    }
    if (path.contains('/auth/v1/user')) {
      return _FakeRequest(
        _FakeResponse(utf8.encode(jsonEncode(_userJson())), 200),
      );
    }
    // صور المنتجات والسلايدر: PNG شفافة 1x1 placeholder.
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

  @override
  void close({bool force = false}) {}
}

class _FakeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

Future<void> _pumpApp(
  WidgetTester tester,
  ProviderContainer container,
  String route,
) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'app_locale': 'ar',
    'onboarding_completed_v1': true,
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
  // اللوجو بيتحمل async؛ نستنى تحميله عشان السكرين ثابتة.
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
  await tester.pump();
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

  testWidgets('screenshot ahmed-29-home-glass-smalltext-2026-12-24', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/home');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '$_outDir/ahmed-29-home-glass-smalltext-2026-12-24.png',
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('screenshot ahmed-30-home-products-glass-smalltext-2026-12-24', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/home');
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -2150),
    );
    await tester.pump(const Duration(milliseconds: 800));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '$_outDir/ahmed-30-home-products-glass-smalltext-2026-12-24.png',
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('screenshot ahmed-31-account-glass-smalltext-2026-12-24', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/account');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '$_outDir/ahmed-31-account-glass-smalltext-2026-12-24.png',
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });
}
