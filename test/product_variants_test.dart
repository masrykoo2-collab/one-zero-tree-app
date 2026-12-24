import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_zero_three_app/features/cart/application/cart_provider.dart';
import 'package:one_zero_three_app/features/cart/domain/entities/cart_line.dart';
import 'package:one_zero_three_app/features/products/domain/entities/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

Product productWith(List<ProductVariant> variants) => Product(
  id: 'p1',
  categoryId: 'c1',
  nameAr: 'منتج',
  nameEn: 'Product',
  brandAr: '',
  brandEn: '',
  descriptionAr: '',
  descriptionEn: '',
  price: 240,
  inStock: true,
  dbId: 'db-p1',
  variants: variants,
);

const black = ProductVariant(
  id: 'v-black',
  labelAr: 'أسود',
  labelEn: 'Black',
  price: 240,
  inStock: true,
  colorHex: '#111111',
);
const white = ProductVariant(
  id: 'v-white',
  labelAr: 'أبيض',
  labelEn: 'White',
  price: 260,
  inStock: true,
  colorHex: '#FFFFFF',
);
const generic = ProductVariant(
  id: 'v-default',
  labelAr: 'Default',
  labelEn: 'Default',
  price: 240,
  inStock: true,
);

void main() {
  group('selectable variants', () {
    test('two labelled variants are selectable', () {
      final product = productWith([black, white]);
      expect(product.hasSelectableVariants, isTrue);
      expect(product.selectableVariants, [black, white]);
      expect(product.defaultVariant, black);
    });

    test('single generic default variant is not a choice', () {
      final product = productWith([generic]);
      expect(product.hasSelectableVariants, isFalse);
      expect(product.defaultVariant, generic);
    });

    test('single labelled variant is shown as the choice', () {
      final product = productWith([black]);
      expect(product.selectableVariants, [black]);
    });

    test('label falls back to Arabic when English is empty', () {
      const variant = ProductVariant(
        id: 'v1',
        labelAr: 'مقاس كبير',
        labelEn: '',
        price: 100,
        inStock: true,
      );
      expect(variant.labelFor(const Locale('en')), 'مقاس كبير');
      expect(variant.hasMeaningfulLabel, isTrue);
      expect(generic.hasMeaningfulLabel, isFalse);
    });
  });

  group('cart lines with variants', () {
    test('unit price and total come from the chosen variant', () {
      final line = CartLine(
        product: productWith([black, white]),
        quantity: 2,
        variant: white,
      );
      expect(line.unitPrice, 260);
      expect(line.total, 520);
      expect(line.matches('p1', 'v-white'), isTrue);
      expect(line.matches('p1', 'v-black'), isFalse);
      expect(line.matches('p1', null), isFalse);
    });

    test('same product with two variants is two cart lines', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final product = productWith([black, white]);
      final cart = container.read(cartProvider.notifier);

      await cart.add(product, variant: black);
      await cart.add(product, variant: white);
      await cart.add(product, variant: black);

      final lines = container.read(cartProvider);
      expect(lines.length, 2);
      expect(lines[0].variant, black);
      expect(lines[0].quantity, 2);
      expect(lines[1].variant, white);
      expect(container.read(cartTotalProvider), 240 * 2 + 260);

      await cart.setQuantity('p1', 1, variantId: 'v-black');
      expect(container.read(cartProvider).first.quantity, 1);

      await cart.remove('p1', variantId: 'v-white');
      final remaining = container.read(cartProvider);
      expect(remaining.length, 1);
      expect(remaining.single.variant, black);
    });

    test('out-of-stock variant cannot be added', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      const soldOut = ProductVariant(
        id: 'v-red',
        labelAr: 'أحمر',
        labelEn: 'Red',
        price: 240,
        inStock: false,
      );
      expect(
        () => container
            .read(cartProvider.notifier)
            .add(productWith([black, soldOut]), variant: soldOut),
        throwsStateError,
      );
    });
  });
}
