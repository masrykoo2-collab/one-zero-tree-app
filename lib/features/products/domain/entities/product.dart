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
    this.dbId,
    this.variants = const [],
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

  /// products.id في قاعدة البيانات (id اللي فوق هو الـslug للروابط).
  final String? dbId;

  /// متغيرات المنتج (مقاس/لون) من product_variants.
  final List<ProductVariant> variants;

  /// المتغيرات اللي العميل يختار بينها فعلًا: أكتر من متغير، أو
  /// متغير واحد بوصف حقيقي (مش الافتراضي العام).
  List<ProductVariant> get selectableVariants {
    final meaningful = variants.where((v) => v.hasMeaningfulLabel).toList();
    if (meaningful.length > 1) return meaningful;
    if (variants.length > 1) return variants;
    return meaningful;
  }

  bool get hasSelectableVariants => selectableVariants.isNotEmpty;

  /// أول متغير متاح للشراء السريع/التسجيل لما العميل ما اختارش.
  ProductVariant? get defaultVariant {
    for (final variant in variants) {
      if (variant.inStock) return variant;
    }
    return variants.firstOrNull;
  }

  Product copyWith({
    int? price,
    bool? inStock,
    List<ProductVariant>? variants,
  }) => Product(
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
    dbId: dbId,
    variants: variants ?? this.variants,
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

/// متغير منتج واحد (مقاس/لون) من جدول product_variants،
/// بسعره ومخزونه هو.
class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.price,
    required this.inStock,
    this.sku,
    this.colorHex,
  });

  final String id;
  final String labelAr;
  final String labelEn;
  final int price;
  final bool inStock;
  final String? sku;
  final String? colorHex;

  String labelFor(Locale locale) {
    final label = locale.languageCode == 'ar' ? labelAr : labelEn;
    return label.trim().isNotEmpty ? label.trim() : labelAr.trim();
  }

  /// وصف حقيقي يختار العميل على أساسه، مش «Default» العام.
  bool get hasMeaningfulLabel {
    final label = labelAr.trim().toLowerCase();
    return label.isNotEmpty &&
        label != 'default' &&
        label != 'افتراضي' &&
        label != 'الافتراضي';
  }
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
