import '../../../products/domain/entities/product.dart';

class CartLine {
  const CartLine({required this.product, required this.quantity, this.variant});

  final Product product;
  final int quantity;

  /// المتغير اللي اختاره العميل (مقاس/لون)، لو المنتج له متغيرات.
  final ProductVariant? variant;

  /// سعر القطعة: سعر المتغير المختار، وإلا سعر المنتج.
  int get unitPrice => variant?.price ?? product.price;

  int get total => unitPrice * quantity;

  /// هوية السطر في السلة: نفس المنتج بمتغيرين مختلفين سطرين.
  bool matches(String productId, String? variantId) =>
      product.id == productId && variant?.id == variantId;

  CartLine copyWith({int? quantity}) {
    return CartLine(
      product: product,
      quantity: quantity ?? this.quantity,
      variant: variant,
    );
  }
}
