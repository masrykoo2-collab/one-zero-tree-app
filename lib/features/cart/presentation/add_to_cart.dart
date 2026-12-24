import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../products/domain/entities/product.dart';
import '../../../core/localization/app_strings.dart';
import '../application/cart_provider.dart';

Future<void> addProductToCart(
  BuildContext context,
  WidgetRef ref,
  Product product, {
  int quantity = 1,
  ProductVariant? variant,
}) async {
  // منتج له متغيرات (مقاس/لون) والعميل لسه ما اختارش: نفتح صفحة
  // المنتج يختار منها بدل ما نضيف متغير عشوائي للسلة.
  if (variant == null && product.hasSelectableVariants) {
    context.push('/products/${product.id}');
    return;
  }
  try {
    await ref
        .read(cartProvider.notifier)
        .add(product, quantity: quantity, variant: variant);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).addedToCart)),
      );
  } on StateError {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppStrings.of(context).outOfStock)));
  } on RangeError {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).quantityLimit)),
    );
  } on PlatformException {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppStrings.of(context).errorTitle)));
  }
}
