import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:one_zero_three_app/features/cart/application/cart_provider.dart';
import 'package:one_zero_three_app/features/products/data/repositories/demo_catalog_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('cart adds, adjusts, removes, and totals demo items', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final product = demoProducts.first;
    final controller = container.read(cartProvider.notifier);

    await controller.add(product);
    await controller.add(product, quantity: 2);

    expect(container.read(cartCountProvider), 3);
    expect(container.read(cartTotalProvider), product.demoPrice * 3);

    await controller.setQuantity(product.id, 4);
    expect(container.read(cartCountProvider), 4);

    await controller.remove(product.id);
    expect(container.read(cartProvider), isEmpty);
  });

  test('cart refuses unavailable products and invalid quantities', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(cartProvider.notifier);
    final unavailable = demoProducts.singleWhere((product) => !product.inStock);

    await expectLater(controller.add(unavailable), throwsStateError);
    await expectLater(
      controller.setQuantity(unavailable.id, 0),
      throwsRangeError,
    );
    expect(container.read(cartProvider), isEmpty);
  });

  test('cart enforces a maximum of 99 per product', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final product = demoProducts.first;
    final controller = container.read(cartProvider.notifier);

    await controller.add(product, quantity: 99);
    await expectLater(controller.add(product), throwsRangeError);

    expect(container.read(cartCountProvider), 99);
    expect(container.read(cartTotalProvider), product.demoPrice * 99);
  });
}
