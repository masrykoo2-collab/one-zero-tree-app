import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/domain/entities/product_category.dart';
import '../data/repositories/supabase_catalog_repository.dart';
import '../domain/entities/product.dart';

/// Real catalog loaded at startup from the website's Supabase project.
/// Overridden in main() with the loaded data.
final catalogDataProvider = Provider<CatalogData>(
  (ref) => const CatalogData.empty(),
);

/// Kept name for existing call sites (search).
final catalogRepositoryProvider = Provider<CatalogData>(
  (ref) => ref.watch(catalogDataProvider),
);

final productsProvider = Provider<List<Product>>(
  (ref) => ref.watch(catalogDataProvider).products,
);

final categoriesProvider = Provider<List<ProductCategory>>(
  (ref) => ref.watch(catalogDataProvider).categories,
);

final productProvider = Provider.family<Product?, String>(
  (ref, id) => ref.watch(catalogDataProvider).productById(id),
);

final categoryProductsProvider = Provider.family<List<Product>, String>(
  (ref, categoryId) =>
      ref.watch(catalogDataProvider).productsForCategory(categoryId),
);
