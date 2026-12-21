import 'dart:ui';

class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.imageUrl,
    this.comingSoon = false,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String? imageUrl;
  final bool comingSoon;

  String nameFor(Locale locale) =>
      locale.languageCode == 'ar' ? nameAr : nameEn;
}
