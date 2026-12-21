import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/domain/entities/product_category.dart';
import '../data/repositories/demo_catalog_repository.dart';
import '../domain/entities/product.dart';

final catalogRepositoryProvider = Provider<DemoCatalogRepository>(
  (ref) => const DemoCatalogRepository(),
);

final productsProvider = Provider<List<Product>>(
  (ref) => ref.watch(catalogRepositoryProvider).getProducts(),
);

final categoriesProvider = Provider<List<ProductCategory>>(
  (ref) => ref.watch(catalogRepositoryProvider).getCategories(),
);

final productProvider = Provider.family<Product?, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).getProduct(id),
);

final categoryProductsProvider = Provider.family<List<Product>, String>(
  (ref, categoryId) =>
      ref.watch(catalogRepositoryProvider).getProductsForCategory(categoryId),
);
