import 'package:flutter_test/flutter_test.dart';

import 'catalog_fixture.dart';

void main() {
  final catalog = loadCatalogFixture();

  test('real catalog sample has 13 categories and real products', () {
    expect(catalog.categories, hasLength(13));
    expect(catalog.products.length, greaterThan(50));
    expect(catalog.products.every((p) => p.price > 0), isTrue);
    expect(catalog.products.every((p) => p.imageUrl != null), isTrue);
  });

  test('search matches Arabic catalog content', () {
    expect(catalog.search('كيسونلي'), isNotEmpty);
    expect(catalog.search('  '), isEmpty);
  });

  test('category results remain limited to the requested category', () {
    final speakers = catalog.productsForCategory('speakers');
    expect(speakers, isNotEmpty);
    expect(speakers.every((p) => p.categoryId == 'speakers'), isTrue);
  });
}
