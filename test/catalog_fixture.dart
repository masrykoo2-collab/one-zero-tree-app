import 'dart:convert';
import 'dart:io';

import 'package:one_zero_three_app/core/config/app_config.dart';
import 'package:one_zero_three_app/features/categories/domain/entities/product_category.dart';
import 'package:one_zero_three_app/features/products/data/repositories/supabase_catalog_repository.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product.dart';

/// Real catalog sample (13 categories, real products/images/prices)
/// captured from the store Supabase project for tests and screenshots.
CatalogData loadCatalogFixture() {
  final raw = File('test/fixtures/catalog_sample.json').readAsStringSync();
  final data = jsonDecode(raw) as Map<String, dynamic>;
  final brands = {
    for (final b in (data['brands'] as List).cast<Map<String, dynamic>>())
      b['slug'] as String: b,
  };
  final images = <String, List<String>>{};
  final primary = <String, String>{};
  for (final row in (data['images'] as List).cast<Map<String, dynamic>>()) {
    final url = AppConfig.absoluteImageUrl(row['url'] as String?);
    images.putIfAbsent(row['product_id'] as String, () => []).add(url);
    if (row['is_primary'] == true) primary[row['product_id'] as String] = url;
  }
  return CatalogData(
    categories: [
      for (final c in (data['categories'] as List).cast<Map<String, dynamic>>())
        ProductCategory(
          id: c['slug'] as String,
          nameAr: c['name_ar'] as String,
          nameEn: c['name_en'] as String,
          imageUrl: AppConfig.absoluteImageUrl(c['image_url'] as String?),
          comingSoon: c['coming_soon'] as bool? ?? false,
        ),
    ],
    products: [
      for (final p in (data['products'] as List).cast<Map<String, dynamic>>())
        Product(
          id: p['slug'] as String,
          categoryId: p['category_slug'] as String,
          nameAr: p['name_ar'] as String,
          nameEn: (p['name_en'] as String?) ?? p['name_ar'] as String,
          brandAr: (brands[p['brand_slug']]?['name_ar'] as String?) ?? '',
          brandEn: (brands[p['brand_slug']]?['name_en'] as String?) ?? '',
          descriptionAr: (p['short_description_ar'] as String?) ?? '',
          descriptionEn: '',
          price: ((p['price'] as num?) ?? 0).round(),
          inStock: false,
          imageUrl: primary[p['id']] ?? images[p['id']]?.firstOrNull,
          galleryUrls: images[p['id']] ?? const [],
          featured: p['featured'] as bool? ?? false,
          isBestSeller: p['is_best_seller'] as bool? ?? false,
        ),
    ],
  );
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
