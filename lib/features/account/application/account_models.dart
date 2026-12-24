/// عنوان محفوظ للعميل (جدول customer_addresses — نفس جدول الموقع).
class CustomerAddress {
  const CustomerAddress({
    required this.id,
    required this.fullName,
    required this.phone,
    this.label = '',
    this.governorate = '',
    this.city = '',
    this.addressLine1 = '',
    this.landmark = '',
    this.isDefault = false,
  });

  final String id;
  final String fullName;
  final String phone;
  final String label;

  /// المحافظة (تتخزن في governorate_code)، والمدينة/المنطقة في city —
  /// نفس أعمدة الموقع عشان العنوان يظهر صح في الاتنين.
  final String governorate;
  final String city;
  final String addressLine1;
  final String landmark;
  final bool isDefault;

  factory CustomerAddress.fromRow(Map<String, dynamic> row) {
    String text(String key) => (row[key] as String?)?.trim() ?? '';
    return CustomerAddress(
      id: text('id'),
      fullName: text('full_name'),
      phone: text('phone'),
      label: text('label'),
      governorate: text('governorate_code'),
      city: text('city'),
      addressLine1: text('address_line1'),
      landmark: text('landmark'),
      isDefault: row['is_default'] == true,
    );
  }

  /// سطر العنوان الكامل للعرض: المحافظة - المدينة - الشارع - علامة مميزة.
  String get displayLine => [
    governorate,
    city,
    addressLine1,
    landmark,
  ].where((part) => part.isNotEmpty).join(' - ');

  Map<String, dynamic> toInsertRow(String customerId) => {
    'customer_id': customerId,
    if (label.isNotEmpty) 'label': label,
    'full_name': fullName,
    'phone': phone,
    if (governorate.isNotEmpty) 'governorate_code': governorate,
    if (city.isNotEmpty) 'city': city,
    if (addressLine1.isNotEmpty) 'address_line1': addressLine1,
    if (landmark.isNotEmpty) 'landmark': landmark,
    'is_default': isDefault,
  };
}

/// مراحل تتبع الطلب بالترتيب (نفس حالات orders في قاعدة البيانات).
const List<String> orderStatusStages = [
  'pending',
  'confirmed',
  'preparing',
  'shipped',
  'out_for_delivery',
  'delivered',
];

/// عدد المراحل اللي خلصت فعلًا لحالة طلب معينة.
/// pending = الطلب وصل (مرحلة واحدة)، delivered = الكل خلص،
/// المرتجع بييجي بعد التوصيل فالخط الزمني كامل،
/// cancelled/غير معروفة = صفر (تتعرض لوحدها مش في الخط الزمني).
int completedStagesForStatus(String status) {
  if (status == 'return_requested' || status == 'returned') {
    return orderStatusStages.length;
  }
  final index = orderStatusStages.indexOf(status);
  return index < 0 ? 0 : index + 1;
}

bool isCancelledStatus(String status) => status == 'cancelled';
