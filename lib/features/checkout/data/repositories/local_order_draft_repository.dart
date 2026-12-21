import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/order_draft.dart';

class LocalOrderDraftRepository {
  const LocalOrderDraftRepository();

  Future<void> save(OrderDraft draft) async {
    if (draft.items.isEmpty) {
      throw ArgumentError.value(
        draft.items,
        'items',
        'Cannot save an empty draft.',
      );
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'last_demo_order_draft',
      jsonEncode({
        'id': draft.id,
        'createdAt': draft.createdAt.toIso8601String(),
        'fullName': draft.fullName,
        'phoneNumber': draft.phoneNumber,
        'address': draft.address,
        'notes': draft.notes,
        'demoTotal': draft.demoTotal,
        'items': [
          for (final item in draft.items)
            {
              'productId': item.productId,
              'quantity': item.quantity,
              'demoUnitPrice': item.demoUnitPrice,
            },
        ],
      }),
    );
  }
}
