import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:one_zero_three_app/features/categories/application/category_picker_provider.dart';
import 'package:one_zero_three_app/features/products/application/catalog_providers.dart';

import 'catalog_fixture.dart';

void main() {
  final catalog = loadCatalogFixture();

  test('real catalog sample has 13 categories and real products', () {
    expect(catalog.categories, hasLength(13));
    expect(catalog.products.length, greaterThan(50));
    expect(catalog.products.every((p) => p.price > 0), isTrue);
    expect(catalog.products.every((p) => p.imageUrl != null), isTrue);
  });

  test('category picker keeps the website category order', () {
    final container = ProviderContainer(
      overrides: [catalogDataProvider.overrideWithValue(catalog)],
    );
    addTearDown(container.dispose);

    expect(
      container
          .read(categoryPickerCategoriesProvider)
          .map((category) => category.id)
          .take(4),
      ['computer', 'speakers', 'chargers', 'cables'],
    );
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
