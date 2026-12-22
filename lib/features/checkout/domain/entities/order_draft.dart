class OrderDraft {
  const OrderDraft({
    required this.id,
    required this.createdAt,
    required this.fullName,
    required this.phoneNumber,
    required this.address,
    required this.items,
    required this.total,
    this.notes,
  });

  final String id;
  final DateTime createdAt;
  final String fullName;
  final String phoneNumber;
  final String address;
  final List<OrderDraftItem> items;
  final int total;
  final String? notes;
}

class OrderDraftItem {
  const OrderDraftItem({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });

  final String productId;
  final int quantity;
  final int unitPrice;
}
