import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../cart/domain/entities/cart_line.dart';
import '../../domain/entities/order_draft.dart';

/// Record-only order saving into the same Supabase tables as the
/// website (one catalog, one dashboard). Best-effort: any failure is
/// swallowed and checkout continues to WhatsApp exactly as before.
/// Needs migration 0007 (anon insert policy) applied; until then the
/// insert is rejected by RLS and WhatsApp remains the record.
Future<void> recordOrderBestEffort({
  required OrderDraft draft,
  required List<CartLine> lines,
  required int subtotal,
  required int shipping,
  required String locale,
}) async {
  try {
    final client = Supabase.instance.client;
    final reference = 'OZT-APP-${draft.id}';
    // Anon has INSERT only (no SELECT), so .select() after insert is
    // rejected by RLS; generate the order id here instead.
    final orderId = _uuidV4();
    await client.from('orders').insert({
      'id': orderId,
      'reference_id': reference,
      'idempotency_key': 'app-${draft.id}',
      'payload_hash': 'app-record-only',
      'status': 'pending',
      if (client.auth.currentUser != null)
        'customer_id': client.auth.currentUser!.id,
      'customer_full_name': draft.fullName,
      'customer_phone': draft.phoneNumber,
      // عقد العنوان/الملحوظة مع الموقع: المحافظة governorate_code،
      // المنطقة city، العنوان بالتفصيل address_line1، وملحوظة
      // المندوب notes (null لو فاضية) — مفيش عمود courier_note.
      if (draft.governorate.isNotEmpty) 'governorate_code': draft.governorate,
      if (draft.area.isNotEmpty) 'city': draft.area,
      'address_line1': draft.address,
      if (draft.landmark.isNotEmpty) 'landmark': draft.landmark,
      'notes': draft.notes,
      'locale': locale,
      'payment_method': 'cod',
      'subtotal_egp': subtotal,
      'shipping_egp': shipping,
      'total_egp': draft.total,
    });
    await client.from('order_items').insert([
      for (final line in lines)
        {
          'order_id': orderId,
          // products.id الحقيقي (مش الـslug) عشان الـFK يقبل،
          // والمتغير المختار نفسه أو الافتراضي لو العميل ما اختارش.
          'product_id': line.product.dbId ?? line.product.id,
          'variant_id':
              line.variant?.id ??
              line.product.defaultVariant?.id ??
              '${line.product.dbId ?? line.product.id}-default',
          'product_name_ar': line.product.nameAr,
          'product_name_en': line.product.nameEn,
          if (line.variant != null) ...{
            'variant_label_ar': line.variant!.labelAr,
            'variant_label_en': line.variant!.labelEn,
            if (line.variant!.sku != null) 'sku': line.variant!.sku,
          },
          'unit_price_egp': line.unitPrice,
          'quantity': line.quantity,
        },
    ]);
  } catch (_) {
    // Record-only: never block checkout; WhatsApp handoff continues.
  }
}

String _uuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}
