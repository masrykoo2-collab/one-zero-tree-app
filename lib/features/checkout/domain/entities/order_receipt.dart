class ReceiptItemData {
  const ReceiptItemData({
    required this.name,
    required this.quantity,
    required this.price,
  });

  final String name;
  final int quantity;
  final int price;
}

/// Everything the receipt/confirmation step needs, captured at checkout
/// from the real order (same data recorded in Supabase).
class OrderReceiptData {
  const OrderReceiptData({
    required this.reference,
    required this.createdAt,
    required this.fullName,
    required this.phoneNumber,
    required this.address,
    required this.items,
    required this.subtotal,
    required this.shipping,
    required this.total,
    required this.whatsappMessage,
    this.notes,
  });

  final String reference;
  final DateTime createdAt;
  final String fullName;
  final String phoneNumber;
  final String address;
  final String? notes;
  final List<ReceiptItemData> items;
  final int subtotal;
  final int shipping;
  final int total;
  final String whatsappMessage;
}
