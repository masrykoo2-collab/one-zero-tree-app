import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/design_system/components/glass_surface.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/categories/domain/entities/product_category.dart';
import 'package:one_zero_three_app/features/categories/presentation/pages/category_products_screen.dart';
import 'package:one_zero_three_app/features/home/presentation/pages/home_screen.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';
import 'package:one_zero_three_app/features/products/data/repositories/supabase_catalog_repository.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product_content.dart';
import 'package:one_zero_three_app/features/products/presentation/pages/product_details_screen.dart';
import 'package:one_zero_three_app/shared/widgets/app_header.dart';

/// ملاحظات 1-3 (2026-12-25): بلوكات وصف المنتج من الداشبورد،
/// هيدر الكاتيجوري المضغوط، وريل الأكثر مبيعًا في الهوم مع
/// اختيار الداشبورد اليدوي لريلات الهوم.

Product _product(
  String id, {
  String categoryId = 'speakers',
  bool isNew = false,
  bool isBestSeller = false,
  bool featured = false,
}) => Product(
  id: id,
  categoryId: categoryId,
  nameAr: 'منتج $id',
  nameEn: 'Product $id',
  brandAr: 'براند',
  brandEn: 'Brand',
  descriptionAr: 'وصف $id',
  descriptionEn: 'Description $id',
  price: 500,
  inStock: true,
  isNew: isNew,
  isBestSeller: isBestSeller,
  featured: featured,
);

CatalogData _catalog({
  List<Product>? products,
  Map<String, List<ProductDescriptionBlock>> descriptionBlocks = const {},
  HomeProductLists homeProductLists = const HomeProductLists(),
}) => CatalogData(
  categories: const [
    ProductCategory(id: 'speakers', nameAr: 'سبيكر', nameEn: 'Speakers'),
  ],
  products: products ?? [_product('a'), _product('b'), _product('c')],
  descriptionBlocks: descriptionBlocks,
  homeProductLists: homeProductLists,
);

Future<void> _pumpScreen(
  WidgetTester tester,
  CatalogData catalog,
  Widget screen, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [catalogDataProvider.overrideWithValue(catalog)],
      child: MaterialApp(
        theme: AppTheme.lightTheme(languageCode: 'ar'),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: GlassBackground(child: screen)),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

class _FakeHeaders extends Fake implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  String? value(String name) =>
      name.toLowerCase() == 'content-type' ? 'image/png' : null;

  @override
  ContentType? get contentType => ContentType('image', 'png');
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(this._bytes);

  final List<int> _bytes;

  @override
  int get statusCode => 200;

  @override
  HttpHeaders get headers => _FakeHeaders();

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
  }) => Stream<List<int>>.fromIterable([_bytes]).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequest extends Fake implements HttpClientRequest {
  @override
  HttpHeaders get headers => _FakeHeaders();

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
  Future<HttpClientResponse> close() async => _FakeResponse(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    ),
  );
}

class _FakeHttpClient extends Fake implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeRequest();

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  void close({bool force = false}) {}
}

class _FakeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = _FakeHttpOverrides());
  tearDownAll(() => HttpOverrides.global = null);

  group('parseDescriptionBlocks', () {
    test('sorts, caps at 3, skips inactive and empty blocks', () {
      final blocks = parseDescriptionBlocks([
        {
          'product_slug': 'a',
          'sort_order': 3,
          'body_ar': 'ثالث',
          'body_en': '',
          'image_url': '/images/banner3.png',
          'is_active': true,
        },
        {
          'product_slug': 'a',
          'sort_order': 1,
          'body_ar': 'أول',
          'body_en': 'First',
          'image_url': 'https://cdn.example.com/banner1.png',
          'is_active': true,
        },
        {
          'product_slug': 'a',
          'sort_order': 2,
          'body_ar': 'مخفي',
          'body_en': '',
          'image_url': null,
          'is_active': false,
        },
        {
          'product_slug': 'a',
          'sort_order': 2,
          'body_ar': '  ',
          'body_en': '',
          'image_url': '',
          'is_active': true,
        },
        {
          'product_slug': 'a',
          'sort_order': 2,
          'body_ar': '',
          'body_en': '',
          'image_url': 'https://cdn.example.com/banner2.png',
          'is_active': true,
        },
        {
          'product_slug': 'a',
          'sort_order': 4,
          'body_ar': 'رابع زيادة',
          'body_en': '',
          'image_url': null,
          'is_active': true,
        },
        {
          'product_slug': ' ',
          'sort_order': 1,
          'body_ar': 'من غير منتج',
          'body_en': '',
          'image_url': null,
          'is_active': true,
        },
      ]);

      expect(blocks.keys, ['a']);
      expect(blocks['a']!.map((b) => b.sortOrder), [1, 2, 3]);
      expect(blocks['a']!.first.bodyAr, 'أول');
      // صورة نسبية بتتكمل على دومين الموقع زي باقي صور الكتالوج.
      expect(
        blocks['a']!.last.imageUrl,
        'https://wan-zero-three.vercel.app/images/banner3.png',
      );
    });

    test('empty rows (missing/empty table) parse to no blocks', () {
      expect(parseDescriptionBlocks(const []), isEmpty);
    });
  });

  group('parseHomeProductLists', () {
    test('orders by sort_order, dedupes, skips inactive/unknown', () {
      final lists = parseHomeProductLists([
        {
          'list_key': 'best_sellers',
          'product_slug': 'b',
          'sort_order': 2,
          'is_active': true,
        },
        {
          'list_key': 'new_arrivals',
          'product_slug': 'c',
          'sort_order': 1,
          'is_active': true,
        },
        {
          'list_key': 'best_sellers',
          'product_slug': 'a',
          'sort_order': 1,
          'is_active': true,
        },
        {
          'list_key': 'best_sellers',
          'product_slug': 'a',
          'sort_order': 3,
          'is_active': true,
        },
        {
          'list_key': 'new_arrivals',
          'product_slug': 'x',
          'sort_order': 2,
          'is_active': false,
        },
        {
          'list_key': 'unknown_list',
          'product_slug': 'a',
          'sort_order': 1,
          'is_active': true,
        },
      ]);

      expect(lists.newArrivals, ['c']);
      expect(lists.bestSellers, ['a', 'b']);
    });

    test('empty rows (missing/empty table) parse to empty lists', () {
      final lists = parseHomeProductLists(const []);
      expect(lists.newArrivals, isEmpty);
      expect(lists.bestSellers, isEmpty);
    });
  });

  group('home rails resolution', () {
    final products = [
      _product('old'),
      _product('new', isNew: true),
      _product('best', isBestSeller: true),
      _product('feat', featured: true),
      _product('newbest', isNew: true, isBestSeller: true),
    ];

    test('automatic new arrivals keeps current scoring, capped at 10', () {
      expect(automaticNewArrivals(products).map((p) => p.id), [
        'newbest',
        'new',
        'best',
        'feat',
        'old',
      ]);
      final many = [for (var i = 0; i < 15; i++) _product('p$i')];
      expect(automaticNewArrivals(many), hasLength(10));
    });

    test('automatic best sellers only includes flagged products', () {
      expect(automaticBestSellers(products).map((p) => p.id), [
        'newbest',
        'best',
      ]);
      expect(automaticBestSellers([_product('a')]), isEmpty);
    });

    test('manual selection wins in dashboard order, missing skipped', () {
      final resolved = resolveHomeRailProducts(
        products: products,
        manualSlugs: const ['feat', 'missing', 'old', 'feat'],
        automatic: automaticNewArrivals(products),
      );
      expect(resolved.map((p) => p.id), ['feat', 'old']);
    });

    test('manual selection with no resolvable product falls back', () {
      final resolved = resolveHomeRailProducts(
        products: products,
        manualSlugs: const ['missing'],
        automatic: automaticBestSellers(products),
      );
      expect(resolved.map((p) => p.id), ['newbest', 'best']);
    });
  });

  testWidgets('category header is compact, default header unchanged', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      _catalog(),
      const CategoryProductsScreen(categoryId: 'speakers'),
    );

    // زرار السهم 40 وأيقونته 20.
    expect(tester.getSize(find.byType(IconButton).first), const Size(40, 40));
    final arrow = tester.widget<Icon>(find.byIcon(Icons.arrow_back));
    expect(arrow.size, 20);
    // العنوان 17 والعدد 12.
    final title = tester.widget<Text>(find.text('سبيكر'));
    expect(title.style?.fontSize, 17);
    final count = tester.widget<Text>(find.text('3 منتج'));
    expect(count.style?.fontSize, 12);
    // البادينج الرأسي 8.
    final headerPadding = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(AppHeader),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(headerPadding.padding, const EdgeInsets.fromLTRB(16, 8, 16, 8));

    // الهيدر العادي في باقي الصفحات زي ما هو: 48/24/20/12.
    await _pumpScreen(
      tester,
      _catalog(),
      const AppHeader(title: 'عنوان', showBack: true),
    );
    expect(tester.getSize(find.byType(IconButton).first), const Size(48, 48));
    expect(tester.widget<Icon>(find.byIcon(Icons.arrow_back)).size, isNull);
    expect(tester.widget<Text>(find.text('عنوان')).style?.fontSize, 20);
    final defaultPadding = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(AppHeader),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(defaultPadding.padding, const EdgeInsets.fromLTRB(16, 12, 16, 12));
  });

  testWidgets('product blocks sit after video, before similar products', (
    tester,
  ) async {
    final catalog = _catalog(
      descriptionBlocks: const {
        'a': [
          ProductDescriptionBlock(
            sortOrder: 1,
            bodyAr: 'نص البلوك الأول',
            imageUrl: 'https://example.com/banner1.png',
          ),
          ProductDescriptionBlock(sortOrder: 2, bodyAr: 'نص البلوك الثاني'),
          ProductDescriptionBlock(
            sortOrder: 3,
            imageUrl: 'https://example.com/banner3.png',
          ),
        ],
      },
    );
    await _pumpScreen(
      tester,
      catalog,
      const ProductDetailsScreen(productId: 'a'),
    );

    final video = find.byKey(const ValueKey<String>('video-review-box'));
    final block1Text = find.text('نص البلوك الأول');
    final banner1 = find.byKey(
      const ValueKey<String>('product-description-banner-1'),
    );
    final block2Text = find.text('نص البلوك الثاني');
    final banner3 = find.byKey(
      const ValueKey<String>('product-description-banner-3'),
    );
    final similar = find.text('منتجات مشابهة');

    expect(video, findsOneWidget);
    expect(block1Text, findsOneWidget);
    expect(banner1, findsOneWidget);
    expect(block2Text, findsOneWidget);
    expect(banner3, findsOneWidget);
    expect(similar, findsOneWidget);

    double top(Finder finder) => tester.getTopLeft(finder).dy;
    expect(top(video), lessThan(top(block1Text)));
    // النص قبل صورة البانر جوّه نفس البلوك.
    expect(top(block1Text), lessThan(top(banner1)));
    expect(top(banner1), lessThan(top(block2Text)));
    expect(top(block2Text), lessThan(top(banner3)));
    expect(top(banner3), lessThan(top(similar)));

    // البانر بنفس نسبة أبعاد كفر الفيديو 16:9.
    final bannerSize = tester.getSize(banner1);
    expect(bannerSize.width / bannerSize.height, closeTo(16 / 9, 0.01));
    final videoSize = tester.getSize(video);
    expect(bannerSize.width, videoSize.width);
  });

  testWidgets('product without blocks shows no block section', (tester) async {
    await _pumpScreen(
      tester,
      _catalog(),
      const ProductDetailsScreen(productId: 'a'),
    );
    expect(
      find.byKey(const ValueKey<String>('product-description-block-1')),
      findsNothing,
    );
    expect(find.text('منتجات مشابهة'), findsOneWidget);
  });

  testWidgets('home shows best sellers rail under new arrivals, manual order', (
    tester,
  ) async {
    final products = [
      _product('a'),
      _product('b'),
      _product('c'),
      _product('d'),
    ];
    final catalog = _catalog(
      products: products,
      homeProductLists: const HomeProductLists(
        newArrivals: ['c', 'a'],
        bestSellers: ['d', 'b'],
      ),
    );
    await _pumpScreen(
      tester,
      catalog,
      const SafeArea(child: HomeScreen()),
      size: const Size(1000, 1600),
    );

    final newRail = find.byKey(
      const ValueKey<String>('home-new-arrivals-rail'),
    );
    final bestRail = find.byKey(
      const ValueKey<String>('home-best-sellers-rail'),
    );
    Scrollable.ensureVisible(tester.element(bestRail), alignment: 0.4);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('وصل حديثًا'), findsOneWidget);
    expect(find.text('الأكثر مبيعًا'), findsOneWidget);
    expect(
      tester.getTopLeft(newRail).dy,
      lessThan(tester.getTopLeft(bestRail).dy),
    );
    // ترتيب الداشبورد اليدوي: في العربي أول منتج على اليمين.
    double dxOf(String name) => tester.getTopLeft(find.text(name)).dx;
    expect(dxOf('منتج c'), greaterThan(dxOf('منتج a')));
    expect(dxOf('منتج d'), greaterThan(dxOf('منتج b')));
  });

  testWidgets('home rails fall back to automatic without manual selection', (
    tester,
  ) async {
    final products = [
      _product('a'),
      _product('b', isNew: true),
      _product('c', isBestSeller: true),
    ];
    await _pumpScreen(
      tester,
      _catalog(products: products),
      const SafeArea(child: HomeScreen()),
      size: const Size(1000, 1600),
    );
    final bestRail = find.byKey(
      const ValueKey<String>('home-best-sellers-rail'),
    );
    Scrollable.ensureVisible(tester.element(bestRail), alignment: 0.4);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الأكثر مبيعًا'), findsOneWidget);
    // الأكثر مبيعًا التلقائي فيه المنتج المعلّم بس.
    final bestNames = find.descendant(
      of: bestRail,
      matching: find.textContaining('منتج'),
    );
    expect(bestNames, findsOneWidget);
    expect(
      find.descendant(of: bestRail, matching: find.text('منتج c')),
      findsOneWidget,
    );
  });

  testWidgets('best sellers rail hides when nothing qualifies', (tester) async {
    await _pumpScreen(
      tester,
      _catalog(),
      const SafeArea(child: HomeScreen()),
      size: const Size(1000, 1600),
    );
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -3000),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('وصل حديثًا'), findsOneWidget);
    expect(find.text('الأكثر مبيعًا'), findsNothing);
  });
}
