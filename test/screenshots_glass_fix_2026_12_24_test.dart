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

/// سكرينشوت إصلاح ملاحظة أشرف 2026-12-24: هيرو التطبيق كان فاضي
/// بأيقونة مكانية لأن الـfake HTTP القديم ما كانش معرّف
/// autoUncompress setter، وNetworkImage بيضبطه قبل كل طلب فبيقع
/// في الـerror placeholder، وباقي الصور كانت PNG شفافة 1x1.
/// هنا الـfake بيخدم صور السلايدر والبانرات الحقيقية من ملفات
/// الموقع المحلية (نفس ملفات wan-zero-three المنشورة، من غير أي
/// ضغط أو تعديل). الكتالوج من fixture وحساب مسجل وهمي.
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

/// لما تبقى true صور السلايدر ترجع 404 عشان نختبر الـfallback المصمم.
bool failHeroImages = false;

class _FakeHttpClient extends Fake implements HttpClient {
  // NetworkImage بيضبط autoUncompress قبل الطلب؛ غياب الـsetter ده
  // كان بيوقّع كل صور Image.network في الـerror placeholder
  // (سبب الهيرو الفاضي بأيقونة مكانية في السكرينشوت).
  @override
  set autoUncompress(bool value) {}

  Future<HttpClientRequest> _handle(Uri url) async {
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
    if (failHeroImages && path.contains('/images/homepage/Slider')) {
      return _FakeRequest(_FakeResponse(const [], 404));
    }
    // صور الهيرو والبانرات والشركاء الحقيقية من ملفات الموقع المحلية.
    final local = _localImageFile(path);
    if (local != null) {
      return _FakeRequest(
        _FakeResponse(
          local.readAsBytesSync(),
          200,
          contentType: path.endsWith('.webp') ? 'image/webp' : 'image/png',
        ),
      );
    }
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

  File? _localImageFile(String path) {
    final name = path.split('/').last;
    final dirs = path.contains('/images/homepage/')
        ? ['../one-zero-three-designs/images-rar/homepage']
        : path.contains('/images/partners/')
        ? ['../wan-zero-three-main/public/images/partners']
        : const <String>[];
    for (final dir in dirs) {
      final file = File('$dir/$name');
      if (file.existsSync()) return file;
    }
    return null;
  }

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => _handle(url);

  @override
  Future<HttpClientRequest> getUrl(Uri url) => _handle(url);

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
  // كاش الصور ما يعدّيش من تيست لتيست (الهيرو الحقيقي/الـfallback).
  PaintingBinding.instance.imageCache
    ..clear()
    ..clearLiveImages();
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

  testWidgets('screenshot home-glass-fix-2026-12-24 (هيرو بصورته الحقيقية)', (
    tester,
  ) async {
    failHeroImages = false;
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/home');
    // الصورة الحقيقية اتحملت: مفيش fallback ولا أيقونة مكانية.
    expect(find.byIcon(Icons.image_outlined), findsNothing);
    expect(find.text('الصورة مش متاحة دلوقتي، دوس للتصفح'), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_outDir/home-glass-fix-2026-12-24.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('هيرو من غير صورة: fallback مصمم بعنوان وكلام صغير', (
    tester,
  ) async {
    failHeroImages = true;
    addTearDown(() => failHeroImages = false);
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(loadCatalogFixture())],
    );
    addTearDown(container.dispose);
    await _pumpApp(tester, container, '/home');
    expect(find.byIcon(Icons.image_outlined), findsNothing);
    expect(find.text('ايربودز وسماعات'), findsWidgets);
    expect(find.text('الصورة مش متاحة دلوقتي، دوس للتصفح'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 15));
  });
}
