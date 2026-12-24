import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../categories/domain/entities/product_category.dart';
import '../../domain/entities/product.dart';

/// The real store catalog, loaded from the same Supabase project as the
/// website (one catalog, one dashboard). Read-only with the publishable
/// key; RLS exposes active products only.
class CatalogData {
  const CatalogData({
    required this.categories,
    required this.products,
    this.loadError,
  });

  const CatalogData.empty({this.loadError})
    : categories = const [],
      products = const [];

  final List<ProductCategory> categories;
  final List<Product> products;
  final String? loadError;

  Product? productById(String id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  List<Product> productsForCategory(String categoryId) =>
      products.where((p) => p.categoryId == categoryId).toList();

  List<Product> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return products
        .where(
          (p) => [
            p.nameAr,
            p.nameEn,
            p.brandAr,
            p.brandEn,
            p.descriptionAr,
          ].any((v) => v.toLowerCase().contains(q)),
        )
        .take(100)
        .toList();
  }
}

Future<List<Map<String, dynamic>>> _fetchAll(
  SupabaseClient client,
  String table,
  String columns, {
  String? orderBy,
}) async {
  const pageSize = 1000;
  // صفحات الجدول الكبير (صور المنتجات 13 ألف+) بتتحمّل دفعات
  // متوازية بدل صفحة ورا صفحة، مع الحفاظ على نفس الترتيب.
  const pagesPerBatch = 8;
  final rows = <Map<String, dynamic>>[];
  for (var batchStart = 0; ; batchStart += pageSize * pagesPerBatch) {
    final pages = await Future.wait([
      for (var i = 0; i < pagesPerBatch; i++)
        () async {
          final from = batchStart + i * pageSize;
          final base = client.from(table).select(columns);
          final ordered = orderBy == null ? base : base.order(orderBy);
          final page = await ordered.range(from, from + pageSize - 1);
          return page.cast<Map<String, dynamic>>();
        }(),
    ]);
    var complete = false;
    for (final page in pages) {
      rows.addAll(page);
      if (page.length < pageSize) {
        complete = true;
        break;
      }
    }
    if (complete) break;
  }
  return rows;
}

Future<CatalogData> loadCatalogFromSupabase(SupabaseClient client) async {
  final tableRows = await Future.wait([
    _fetchAll(
      client,
      'categories',
      'slug,name_ar,name_en,image_url,coming_soon,sort_order',
      orderBy: 'sort_order,slug',
    ),
    _fetchAll(client, 'brands', 'slug,name_ar,name_en', orderBy: 'slug'),
    _fetchAll(
      client,
      'products',
      'id,slug,category_slug,brand_slug,name_ar,name_en,'
          'short_description_ar,short_description_en,long_description_ar,'
          'long_description_en,price,featured,is_best_seller,is_new,'
          'youtube_video_url,video_cover_mobile_url,review_cover_image_url,sort_order',
      orderBy: 'sort_order,id',
    ),
    _fetchAll(
      client,
      'public_product_variants',
      'variant_id,product_id,label_ar,label_en,price_egp,in_stock,sku,'
          'sort_order,color_hex',
      orderBy: 'product_id,sort_order',
    ),
    _fetchAll(
      client,
      'product_images',
      'product_id,url,is_primary,sort_order',
      orderBy: 'product_id,sort_order',
    ),
  ]);
  final categoryRows = tableRows[0];
  final brandRows = tableRows[1];
  final productRows = tableRows[2];
  final variantRows = tableRows[3];
  final imageRows = tableRows[4];
  final brandNames = {
    for (final b in brandRows)
      b['slug'] as String: (
        ar: (b['name_ar'] as String?) ?? (b['slug'] as String),
        en: (b['name_en'] as String?) ?? (b['slug'] as String),
      ),
  };
  final inStock = <String, bool>{};
  final variantPrice = <String, num>{};
  final variantsByProduct = <String, List<ProductVariant>>{};
  for (final v in variantRows) {
    final id = v['product_id'] as String;
    inStock[id] = (inStock[id] ?? false) || (v['in_stock'] as bool? ?? false);
    variantPrice.putIfAbsent(id, () => (v['price_egp'] as num?) ?? 0);
    variantsByProduct
        .putIfAbsent(id, () => [])
        .add(
          ProductVariant(
            id: '${v['variant_id']}',
            labelAr: (v['label_ar'] as String?) ?? '',
            labelEn: (v['label_en'] as String?) ?? '',
            price: ((v['price_egp'] as num?) ?? 0).round(),
            inStock: v['in_stock'] as bool? ?? false,
            sku: v['sku'] as String?,
            colorHex: v['color_hex'] as String?,
          ),
        );
  }
  final images = <String, List<String>>{};
  final primary = <String, String>{};
  for (final row in imageRows) {
    final id = row['product_id'] as String;
    final url = AppConfig.absoluteImageUrl(row['url'] as String?);
    if (url.isEmpty) continue;
    images.putIfAbsent(id, () => []).add(url);
    if (row['is_primary'] == true) primary[id] = url;
  }

  final categories = [
    for (final c in categoryRows)
      ProductCategory(
        id: c['slug'] as String,
        nameAr: (c['name_ar'] as String?) ?? '',
        nameEn: (c['name_en'] as String?) ?? '',
        imageUrl: AppConfig.absoluteImageUrl(c['image_url'] as String?),
        comingSoon: c['coming_soon'] as bool? ?? false,
      ),
  ];

  final products = [
    for (final p in productRows)
      Product(
        id: (p['slug'] as String?) ?? (p['id'] as String),
        categoryId: (p['category_slug'] as String?) ?? '',
        nameAr: (p['name_ar'] as String?) ?? '',
        nameEn: (p['name_en'] as String?) ?? (p['name_ar'] as String?) ?? '',
        brandAr: brandNames[p['brand_slug']]?.ar ?? '',
        brandEn: brandNames[p['brand_slug']]?.en ?? '',
        descriptionAr:
            (p['long_description_ar'] as String?) ??
            (p['short_description_ar'] as String?) ??
            '',
        descriptionEn:
            (p['long_description_en'] as String?) ??
            (p['short_description_en'] as String?) ??
            '',
        price: ((variantPrice[p['id']] ?? (p['price'] as num?) ?? 0)).round(),
        inStock: inStock[p['id']] ?? false,
        imageUrl: primary[p['id']] ?? images[p['id']]?.firstOrNull,
        galleryUrls: images[p['id']] ?? const [],
        videoReviewUrl: p['youtube_video_url'] as String?,
        videoCoverMobileUrl: () {
          final mobile = AppConfig.absoluteImageUrl(
            p['video_cover_mobile_url'] as String?,
          );
          if (mobile.isNotEmpty) return mobile;
          final review = AppConfig.absoluteImageUrl(
            p['review_cover_image_url'] as String?,
          );
          return review.isEmpty ? null : review;
        }(),
        featured: p['featured'] as bool? ?? false,
        isBestSeller: p['is_best_seller'] as bool? ?? false,
        isNew: p['is_new'] as bool? ?? false,
        dbId: p['id'] as String?,
        variants: variantsByProduct[p['id']] ?? const [],
      ),
  ];

  return CatalogData(categories: categories, products: products);
}

/// Lightweight stock/price refresh: re-reads only the public variants
/// view (the same source the catalog load uses) so quantity changes made
/// in the dashboard appear without restarting the app.
Future<Map<String, ({bool inStock, int price})>> fetchStockState(
  SupabaseClient client,
) async {
  final variantRows = await _fetchAll(
    client,
    'public_product_variants',
    'product_id,price_egp,in_stock',
    orderBy: 'product_id',
  );
  final state = <String, ({bool inStock, int price})>{};
  for (final v in variantRows) {
    final id = v['product_id'] as String;
    final prev = state[id];
    state[id] = (
      inStock: (prev?.inStock ?? false) || (v['in_stock'] as bool? ?? false),
      price: prev?.price ?? ((v['price_egp'] as num?) ?? 0).round(),
    );
  }
  return state;
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
