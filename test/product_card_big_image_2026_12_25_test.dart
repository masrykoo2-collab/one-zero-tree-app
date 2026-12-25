import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide List;
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/shared/widgets/product_card.dart';
import 'catalog_fixture.dart';
import 'dart:io';
import 'package:flutter/services.dart';
Future<void> loadFonts() async { final a=FontLoader('IBM Plex Sans Arabic'); for(final f in ['Regular','Medium','SemiBold','Bold']) a.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$f.ttf')); await a.load(); }
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 setUpAll(() async { await loadFonts(); HttpOverrides.global = _FakeHttp(); TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => Directory.systemTemp.path); });
 testWidgets('big image out of stock below', (tester) async {
  tester.view.physicalSize = const Size(780, 1100); tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final products = loadCatalogFixture().products.take(2).toList();
  await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme(languageCode: 'ar'), locale: const Locale('ar'), supportedLocales: const [Locale('ar'), Locale('en')], localizationsDelegates: GlobalMaterialLocalizations.delegates, home: Scaffold(body: GridView.count(crossAxisCount: 2, childAspectRatio: 0.43, padding: const EdgeInsets.all(12), mainAxisSpacing: 12, crossAxisSpacing: 12, children: [for (final p in products) ProductCard(product: p, onTap: (){}, onAdd: (){})]))));
  await tester.pump(const Duration(seconds: 2));
  expect(find.text('نفد من المخزون'), findsNWidgets(2));
  await expectLater(find.byType(Scaffold), matchesGoldenFile('screenshots/product-card-big-image-out-of-stock-below-2026-12-25.png'));
 });
}

class _FakeHttp extends HttpOverrides {
  @override HttpClient createHttpClient(SecurityContext? c) => _Client();
}
class _Client extends Fake implements HttpClient {
  @override Future<HttpClientRequest> getUrl(Uri u) async => _Req();
  @override Future<HttpClientRequest> openUrl(String m, Uri u) async => _Req();
}
class _Req extends Fake implements HttpClientRequest {
  @override HttpHeaders get headers => _Headers();
  @override Future<HttpClientResponse> close() async => _Res();
}
class _Headers extends Fake implements HttpHeaders {
  @override void set(String n, Object v, {bool preserveHeaderCase = false}) {}
  @override void add(String n, Object v, {bool preserveHeaderCase = false}) {}
}
class _Res extends Fake implements HttpClientResponse {
  final _bytes = File('test/fixtures/product-card-sample.jpg').readAsBytesSync();
  @override int get statusCode => 200;
  @override int get contentLength => _bytes.length;
  @override HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override StreamSubscription<List<int>> listen(void Function(List<int>)? onData, {Function? onError, void Function()? onDone, bool? cancelOnError}) => Stream.value(_bytes).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
}
