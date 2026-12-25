import 'dart:ui';

import 'product.dart';

/// بلوك وصف إضافي لمنتج واحد من جدول product_description_blocks
/// (بيتحكم فيه من الداشبورد): نص وبعده صورة بانر، لحد 3 بلوكات
/// تحت فيديو الشرح في صفحة المنتج.
class ProductDescriptionBlock {
  const ProductDescriptionBlock({
    required this.sortOrder,
    this.bodyAr = '',
    this.bodyEn = '',
    this.imageUrl,
  });

  final int sortOrder;
  final String bodyAr;
  final String bodyEn;
  final String? imageUrl;

  /// نص البلوك بلغة الواجهة، ولو فاضي بيقع على اللغة التانية
  /// بدل ما البلوك يختفي وهو له محتوى.
  String bodyFor(Locale locale) {
    final primary = locale.languageCode == 'ar' ? bodyAr : bodyEn;
    if (primary.trim().isNotEmpty) return primary.trim();
    final fallback = locale.languageCode == 'ar' ? bodyEn : bodyAr;
    return fallback.trim();
  }

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  /// بلوك فاضي تمامًا (لا نص ولا صورة) ما يتعرضش.
  bool get isEmpty =>
      bodyAr.trim().isEmpty && bodyEn.trim().isEmpty && !hasImage;
}

/// اختيار الداشبورد اليدوي لريلات الهوم من جدول home_product_lists:
/// سلاجز المنتجات بترتيب العرض لكل ريل. قائمة فاضية معناها مفيش
/// اختيار يدوي، والريل يرجع لسلوكه التلقائي.
class HomeProductLists {
  const HomeProductLists({
    this.newArrivals = const [],
    this.bestSellers = const [],
  });

  static const String newArrivalsKey = 'new_arrivals';
  static const String bestSellersKey = 'best_sellers';

  final List<String> newArrivals;
  final List<String> bestSellers;
}

/// ترتيب ريل «وصل حديثًا» التلقائي الحالي: الجديد الأول، بعده
/// الأكثر مبيعًا، بعده المميز، وترتيب الكتالوج جوّه كل مجموعة.
/// أول 10 بس زي ما الريل كان بيعرض.
List<Product> automaticNewArrivals(List<Product> products) {
  final indexed = products.indexed.toList()
    ..sort((a, b) {
      int score(Product p) =>
          (p.isNew ? 4 : 0) + (p.isBestSeller ? 2 : 0) + (p.featured ? 1 : 0);
      final byScore = score(b.$2).compareTo(score(a.$2));
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
  return indexed.map((entry) => entry.$2).take(10).toList(growable: false);
}

/// ترتيب ريل «الأكثر مبيعًا» التلقائي: المنتجات المعلّمة
/// is_best_seller بس (مش بنلصق اللقب على منتجات عشوائية)،
/// الجديد/المميز الأول جوّاها، أول 10.
List<Product> automaticBestSellers(List<Product> products) {
  final indexed = products.indexed.where((e) => e.$2.isBestSeller).toList()
    ..sort((a, b) {
      int score(Product p) => (p.isNew ? 2 : 0) + (p.featured ? 1 : 0);
      final byScore = score(b.$2).compareTo(score(a.$2));
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
  return indexed.map((entry) => entry.$2).take(10).toList(growable: false);
}

/// منتجات ريل الهوم: اختيار الداشبورد اليدوي بترتيبه لو موجود
/// (سلاج مش موجود في الكتالوج بيعدّي، والتكرار بيعدّي)، وإلا
/// الترتيب التلقائي. اختيار يدوي ما اتحلّش منه ولا منتج يرجع
/// للتلقائي بدل ريل فاضي.
List<Product> resolveHomeRailProducts({
  required List<Product> products,
  required List<String> manualSlugs,
  required List<Product> automatic,
}) {
  if (manualSlugs.isEmpty) return automatic;
  final bySlug = {for (final product in products) product.id: product};
  final seen = <String>{};
  final resolved = <Product>[
    for (final slug in manualSlugs)
      if (seen.add(slug) && bySlug[slug] != null) bySlug[slug]!,
  ];
  return resolved.isEmpty ? automatic : resolved;
}
