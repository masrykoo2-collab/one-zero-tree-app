class OrderDraft {
  const OrderDraft({
    required this.id,
    required this.createdAt,
    required this.fullName,
    required this.phoneNumber,
    required this.address,
    required this.items,
    required this.total,
    this.governorate = '',
    this.area = '',
    this.landmark = '',
    this.notes,
  });

  final String id;
  final DateTime createdAt;
  final String fullName;
  final String phoneNumber;

  /// العنوان بالتفصيل فقط (شارع/عمارة/شقة) — المحافظة والمنطقة
  /// اختيار منفصل، وبيتخزنوا في governorate_code وcity.
  final String address;
  final String governorate;
  final String area;
  final String landmark;
  final List<OrderDraftItem> items;
  final int total;

  /// ملحوظة المندوب الاختيارية — بتتخزن في orders.notes
  /// (ونفس الحقل في p_customer.notes لطلب المحفظة).
  final String? notes;

  String get displayAddress => [
    governorate,
    area,
    address,
    landmark,
  ].where((part) => part.trim().isNotEmpty).join(' - ');
}

class OrderDraftItem {
  const OrderDraftItem({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    this.variantId,
    this.variantLabel,
  });

  final String productId;
  final int quantity;
  final int unitPrice;

  /// المتغير المختار (مقاس/لون) لو المنتج له متغيرات.
  final String? variantId;
  final String? variantLabel;
}
