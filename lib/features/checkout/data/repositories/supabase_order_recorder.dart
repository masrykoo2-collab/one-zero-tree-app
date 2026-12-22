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
    final inserted = await client
        .from('orders')
        .insert({
          'reference_id': reference,
          'idempotency_key': 'app-${draft.id}',
          'payload_hash': 'app-record-only',
          'status': 'pending',
          'customer_full_name': draft.fullName,
          'customer_phone': draft.phoneNumber,
          'address_line1': draft.address,
          'notes': draft.notes,
          'locale': locale,
          'payment_method': 'cod',
          'subtotal_egp': subtotal,
          'shipping_egp': shipping,
          'total_egp': draft.total,
        })
        .select('id')
        .single();
    await client.from('order_items').insert([
      for (final line in lines)
        {
          'order_id': inserted['id'],
          'product_id': line.product.id,
          'variant_id': '${line.product.id}-default',
          'product_name_ar': line.product.nameAr,
          'product_name_en': line.product.nameEn,
          'unit_price_egp': line.product.price,
          'quantity': line.quantity,
        },
    ]);
  } catch (_) {
    // Record-only: never block checkout; WhatsApp handoff continues.
  }
}
