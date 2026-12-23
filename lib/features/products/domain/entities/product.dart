import 'dart:ui';

class Product {
  const Product({
    required this.id,
    required this.categoryId,
    required this.nameAr,
    required this.nameEn,
    required this.brandAr,
    required this.brandEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.price,
    required this.inStock,
    this.imageUrl,
    this.galleryUrls = const [],
    this.specifications = const [],
    this.videoReviewUrl,
    this.videoCoverMobileUrl,
    this.featured = false,
    this.isBestSeller = false,
    this.isNew = false,
  });

  final String id;
  final String categoryId;
  final String nameAr;
  final String nameEn;
  final String brandAr;
  final String brandEn;
  final String descriptionAr;
  final String descriptionEn;
  final int price;
  final bool inStock;
  final String? imageUrl;
  final List<String> galleryUrls;
  final List<ProductSpecification> specifications;
  final String? videoReviewUrl;
  final String? videoCoverMobileUrl;
  final bool featured;
  final bool isBestSeller;
  final bool isNew;

  Product copyWith({int? price, bool? inStock}) => Product(
    id: id,
    categoryId: categoryId,
    nameAr: nameAr,
    nameEn: nameEn,
    brandAr: brandAr,
    brandEn: brandEn,
    descriptionAr: descriptionAr,
    descriptionEn: descriptionEn,
    price: price ?? this.price,
    inStock: inStock ?? this.inStock,
    imageUrl: imageUrl,
    galleryUrls: galleryUrls,
    specifications: specifications,
    videoReviewUrl: videoReviewUrl,
    videoCoverMobileUrl: videoCoverMobileUrl,
    featured: featured,
    isBestSeller: isBestSeller,
    isNew: isNew,
  );

  String nameFor(Locale locale) =>
      locale.languageCode == 'ar' ? nameAr : nameEn;

  String brandFor(Locale locale) =>
      locale.languageCode == 'ar' ? brandAr : brandEn;

  String descriptionFor(Locale locale) =>
      locale.languageCode == 'ar' ? descriptionAr : descriptionEn;
}

class ProductSpecification {
  const ProductSpecification({
    required this.labelAr,
    required this.labelEn,
    required this.valueAr,
    required this.valueEn,
  });

  final String labelAr;
  final String labelEn;
  final String valueAr;
  final String valueEn;

  String labelFor(Locale locale) =>
      locale.languageCode == 'ar' ? labelAr : labelEn;

  String valueFor(Locale locale) =>
      locale.languageCode == 'ar' ? valueAr : valueEn;
}
