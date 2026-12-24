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
    this.governorate = '',
    this.area = '',
    this.landmark = '',
    this.notes,
    this.walletDiscount = 0,
    this.walletBalanceAfter,
  });

  final String reference;
  final DateTime createdAt;
  final String fullName;
  final String phoneNumber;

  /// العنوان بالتفصيل فقط؛ المحافظة والمنطقة منفصلين.
  final String address;
  final String governorate;
  final String area;
  final String landmark;

  /// ملحوظة المندوب الاختيارية (orders.notes).
  final String? notes;

  String get displayAddress => [
    governorate,
    area,
    address,
    landmark,
  ].where((part) => part.trim().isNotEmpty).join(' - ');
  final List<ReceiptItemData> items;
  final int subtotal;
  final int shipping;
  final int total;
  final String whatsappMessage;

  /// خصم المحفظة الحقيقي من رد السيرفر (صفر في الطلب العادي).
  final int walletDiscount;

  /// رصيد المحفظة بعد الخصم من رد السيرفر، لو الطلب بمحفظة.
  final int? walletBalanceAfter;
}
