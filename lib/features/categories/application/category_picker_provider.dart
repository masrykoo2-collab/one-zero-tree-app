import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../products/application/catalog_providers.dart';
import '../domain/entities/product_category.dart';

const _categoryPickerOrder = [
  'computer',
  'speakers',
  'chargers',
  'cables',
  'smart-watches',
  'power-bank',
  'airpods-earbuds',
  'headphones',
  'lighting-photography',
  'holders',
  'phone-cases',
  'gaming',
  'other',
];

final categoryPickerCategoriesProvider = Provider<List<ProductCategory>>((ref) {
  final categories = ref.watch(categoriesProvider);
  final ordered = <ProductCategory>[];

  for (final id in _categoryPickerOrder) {
    ordered.addAll(categories.where((category) => category.id == id));
  }
  ordered.addAll(
    categories.where((category) => !_categoryPickerOrder.contains(category.id)),
  );

  return List.unmodifiable(ordered);
});
