import 'package:flutter_test/flutter_test.dart';

import 'package:one_zero_three_app/features/products/data/repositories/demo_catalog_repository.dart';

void main() {
  const repository = DemoCatalogRepository();

  test('search matches Arabic and English catalog content', () {
    expect(repository.search('ميكروفون'), hasLength(1));
    expect(repository.search('tripod'), hasLength(1));
    expect(repository.search('  '), isEmpty);
  });

  test('category results remain limited to the requested category', () {
    final chargingProducts = repository.getProductsForCategory('charging');

    expect(chargingProducts, hasLength(2));
    expect(
      chargingProducts.every((product) => product.categoryId == 'charging'),
      isTrue,
    );
  });

  test('demo catalog includes unavailable products without removing them', () {
    final unavailable = repository.getProducts().where(
      (product) => !product.inStock,
    );

    expect(unavailable, hasLength(1));
  });
}
