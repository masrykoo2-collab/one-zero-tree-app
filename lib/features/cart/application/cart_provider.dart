import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../products/application/catalog_providers.dart';
import '../../offers/used_iphones.dart';
import '../../products/domain/entities/product.dart';
import '../domain/entities/cart_line.dart';

final cartProvider = NotifierProvider<CartController, List<CartLine>>(
  CartController.new,
);

final cartCountProvider = Provider<int>(
  (ref) =>
      ref.watch(cartProvider).fold(0, (count, line) => count + line.quantity),
);

final cartTotalProvider = Provider<int>(
  (ref) => ref.watch(cartProvider).fold(0, (total, line) => total + line.total),
);

class CartController extends Notifier<List<CartLine>> {
  static const _storageKey = 'cart_v1';
  bool _userChangedState = false;
  bool _restoreStarted = false;

  @override
  List<CartLine> build() {
    // الكتالوج بيتحمّل في الخلفية بعد أول فريم؛ استرجع السلة
    // أول ما يوصل بدل ما تضيع لو التطبيق فتح قبل اكتماله.
    ref.listen(productsProvider, (previous, next) {
      if (next.isNotEmpty) unawaited(_restore(next));
    });
    final products = ref.read(productsProvider);
    if (products.isNotEmpty) unawaited(_restore(products));
    return const [];
  }

  Future<void> add(
    Product product, {
    int quantity = 1,
    ProductVariant? variant,
  }) async {
    if (!(variant?.inStock ?? product.inStock)) {
      throw StateError('Cannot add an out-of-stock product.');
    }
    if (quantity < 1 || quantity > 99) {
      throw RangeError.range(quantity, 1, 99, 'quantity');
    }

    final existingIndex = state.indexWhere(
      (line) => line.matches(product.id, variant?.id),
    );
    final updated = [...state];
    if (existingIndex == -1) {
      updated.add(
        CartLine(product: product, quantity: quantity, variant: variant),
      );
    } else {
      final nextQuantity = updated[existingIndex].quantity + quantity;
      if (nextQuantity > 99) {
        throw RangeError.range(nextQuantity, 1, 99, 'quantity');
      }
      updated[existingIndex] = updated[existingIndex].copyWith(
        quantity: nextQuantity,
      );
    }
    state = List.unmodifiable(updated);
    _userChangedState = true;
    await _persist();
  }

  Future<void> setQuantity(
    String productId,
    int quantity, {
    String? variantId,
  }) async {
    if (quantity < 1 || quantity > 99) {
      throw RangeError.range(quantity, 1, 99, 'quantity');
    }

    state = List.unmodifiable(
      state
          .map(
            (line) => line.matches(productId, variantId)
                ? line.copyWith(quantity: quantity)
                : line,
          )
          .toList(),
    );
    _userChangedState = true;
    await _persist();
  }

  Future<void> remove(String productId, {String? variantId}) async {
    state = List.unmodifiable(
      state.where((line) => !line.matches(productId, variantId)).toList(),
    );
    _userChangedState = true;
    await _persist();
  }

  Future<void> clear() async {
    state = const [];
    _userChangedState = true;
    await _persist();
  }

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode([
        for (final line in state)
          {
            'productId': line.product.id,
            'quantity': line.quantity,
            if (line.variant != null) 'variantId': line.variant!.id,
          },
      ]),
    );
  }

  Future<void> _restore(List<Product> catalogProducts) async {
    if (_restoreStarted) return;
    _restoreStarted = true;
    final products = [...catalogProducts, ...usedIphoneProducts];
    final preferences = await SharedPreferences.getInstance();
    final serialized = preferences.getString(_storageKey);
    if (serialized == null) return;

    final decoded = jsonDecode(serialized);
    if (decoded is! List) {
      throw const FormatException('Stored cart must be a list.');
    }

    final restored = <CartLine>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Stored cart line is invalid.');
      }
      final productId = entry['productId'];
      final quantity = entry['quantity'];
      if (productId is! String ||
          quantity is! int ||
          quantity < 1 ||
          quantity > 99) {
        throw const FormatException('Stored cart line has invalid fields.');
      }
      final matches = products.where((product) => product.id == productId);
      if (matches.isEmpty) continue; // product removed from catalog
      final product = matches.first;
      final variantId = entry['variantId'];
      ProductVariant? variant;
      if (variantId is String) {
        for (final candidate in product.variants) {
          if (candidate.id == variantId) variant = candidate;
        }
      }
      restored.add(
        CartLine(product: product, quantity: quantity, variant: variant),
      );
    }

    if (!_userChangedState) {
      state = List.unmodifiable(restored);
    }
  }
}
