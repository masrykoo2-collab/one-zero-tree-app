import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../account/application/auth_service.dart';

/// منتجات طلب حقيقي لتتبع الطلب، مع صورة المنتج الأساسية لو متاحة.
///
/// order_items نفسها مفيهاش صورة، فالصورة بتتاخد من product_images
/// (نفس مصدر الكتالوج) برقم المنتج. كل ده best-effort: أي فشل في
/// جلب الصور بيخلي البلاطات تعرض أول حرف من اسم المنتج، وأي فشل في
/// الاستعلام الأساسي بيرجع لاستعلام AuthService الحالي.
Future<List<Map<String, dynamic>>> fetchOrderItemsWithImages(
  String orderId,
) async {
  if (orderId.isEmpty) return const [];
  SupabaseClient client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    return AuthService.fetchOrderItems(orderId);
  }
  try {
    final rows = await client
        .from('order_items')
        .select(
          'product_id, product_name_ar, product_name_en, '
          'variant_label_ar, variant_label_en, unit_price_egp, quantity',
        )
        .eq('order_id', orderId);
    final items = [
      for (final row in rows as List) Map<String, dynamic>.from(row as Map),
    ];
    final productIds = {
      for (final item in items)
        if ('${item['product_id'] ?? ''}'.isNotEmpty) '${item['product_id']}',
    }.toList();
    if (productIds.isEmpty) return items;
    try {
      final imageRows = await client
          .from('product_images')
          .select('product_id, url, is_primary, sort_order')
          .inFilter('product_id', productIds)
          .order('sort_order', ascending: true);
      return mergeOrderItemImages(items, [
        for (final row in imageRows as List)
          Map<String, dynamic>.from(row as Map),
      ]);
    } catch (_) {
      // الصور اختيارية للعرض؛ المنتجات نفسها أهم.
      return items;
    }
  } catch (_) {
    return AuthService.fetchOrderItems(orderId);
  }
}

/// دمج صور المنتجات في صفوف order_items: الصورة الأساسية (is_primary)
/// أولًا، وإلا أول صورة بترتيب sort_order. بيضيف مفتاح image_url بس،
/// وباقي بيانات الصف زي ما هي.
List<Map<String, dynamic>> mergeOrderItemImages(
  List<Map<String, dynamic>> items,
  List<Map<String, dynamic>> imageRows,
) {
  final sorted = [...imageRows]
    ..sort((a, b) {
      final orderA = (a['sort_order'] as num?)?.toInt() ?? 0;
      final orderB = (b['sort_order'] as num?)?.toInt() ?? 0;
      return orderA.compareTo(orderB);
    });
  final primary = <String, String>{};
  final first = <String, String>{};
  for (final row in sorted) {
    final productId = '${row['product_id'] ?? ''}';
    final url = AppConfig.absoluteImageUrl(row['url'] as String?);
    if (productId.isEmpty || url.isEmpty) continue;
    first.putIfAbsent(productId, () => url);
    if (row['is_primary'] == true) primary.putIfAbsent(productId, () => url);
  }
  return [
    for (final item in items)
      {
        ...item,
        if ((primary['${item['product_id'] ?? ''}'] ??
                first['${item['product_id'] ?? ''}']) !=
            null)
          'image_url':
              primary['${item['product_id'] ?? ''}'] ??
              first['${item['product_id'] ?? ''}'],
      },
  ];
}
