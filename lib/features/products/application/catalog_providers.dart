import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../categories/domain/entities/product_category.dart';
import '../data/repositories/supabase_catalog_repository.dart';
import '../domain/entities/product.dart';
import '../domain/entities/product_content.dart';
import '../../offers/used_iphones.dart';

/// Real catalog loaded in the background at startup from the
/// website's Supabase project, so the first frame never waits for it.
final catalogStateProvider = StateProvider<CatalogData>(
  (ref) => const CatalogData.empty(),
);

final catalogDataProvider = Provider<CatalogData>(
  (ref) => ref.watch(catalogStateProvider),
);

final catalogLoadingProvider = StateProvider<bool>((ref) => false);

/// Live stock/price overrides refreshed from the public variants view,
/// so dashboard quantity changes appear without restarting the app.
/// Empty until the first refresh; catalog values are used meanwhile.
final stockStateProvider =
    StateProvider<Map<String, ({bool inStock, int price})>>((ref) => const {});

bool _refreshingStock = false;

Future<void> refreshCatalogStockState(WidgetRef ref) async {
  if (_refreshingStock) return;
  _refreshingStock = true;
  try {
    final state = await fetchStockState(Supabase.instance.client)
        .timeout(const Duration(seconds: 30));
    if (state.isNotEmpty) {
      ref.read(stockStateProvider.notifier).state = state;
    }
  } catch (_) {
    // Keep the last good values; next refresh retries.
  } finally {
    _refreshingStock = false;
  }
}

/// Kept name for existing call sites (search).
final catalogRepositoryProvider = Provider<CatalogData>(
  (ref) => ref.watch(catalogDataProvider),
);

final productsProvider = Provider<List<Product>>((ref) {
  final products = ref.watch(catalogDataProvider).products;
  final stock = ref.watch(stockStateProvider);
  if (stock.isEmpty) return products;
  return [
    for (final p in products)
      stock[p.id] == null
          ? p.copyWith(inStock: false)
          : p.copyWith(
              inStock: stock[p.id]!.inStock,
              price: stock[p.id]!.price,
            ),
  ];
});

final categoriesProvider = Provider<List<ProductCategory>>(
  (ref) => ref.watch(catalogDataProvider).categories,
);

final productProvider = Provider.family<Product?, String>((ref, id) {
  for (final product in ref.watch(productsProvider)) {
    if (product.id == id) return product;
  }
  for (final product in usedIphoneProducts) {
    if (product.id == id) return product;
  }
  return null;
});

final categoryProductsProvider = Provider.family<List<Product>, String>(
  (ref, categoryId) => ref
      .watch(productsProvider)
      .where((p) => p.categoryId == categoryId)
      .toList(),
);

/// بلوكات الوصف الإضافية لمنتج (لحد 3، مرتبة) من الداشبورد.
/// فاضية لو الجدول مش موجود/فاضي، فصفحة المنتج ما تعرضش حاجة.
final productDescriptionBlocksProvider =
    Provider.family<List<ProductDescriptionBlock>, String>(
      (ref, productSlug) =>
          ref.watch(catalogDataProvider).descriptionBlocks[productSlug] ??
          const [],
    );

/// اختيار الداشبورد اليدوي لريلات الهوم؛ قوائم فاضية معناها
/// الريلات على ترتيبها التلقائي.
final homeProductListsProvider = Provider<HomeProductLists>(
  (ref) => ref.watch(catalogDataProvider).homeProductLists,
);
