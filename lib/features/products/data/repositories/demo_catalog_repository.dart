import '../../../categories/domain/entities/product_category.dart';
import '../../domain/entities/product.dart';

class DemoCatalogRepository {
  const DemoCatalogRepository();

  List<Product> getProducts() => demoProducts;

  List<ProductCategory> getCategories() => demoCategories;

  Product? getProduct(String id) {
    for (final product in demoProducts) {
      if (product.id == id) return product;
    }
    return null;
  }

  List<Product> getProductsForCategory(String categoryId) {
    return demoProducts
        .where((product) => product.categoryId == categoryId)
        .toList(growable: false);
  }

  List<Product> search(String query) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return const [];

    return demoProducts
        .where((product) {
          return [
            product.nameAr,
            product.nameEn,
            product.brandAr,
            product.brandEn,
            product.descriptionAr,
            product.descriptionEn,
          ].any((value) => value.toLowerCase().contains(normalizedQuery));
        })
        .toList(growable: false);
  }
}

const demoCategories = <ProductCategory>[
  ProductCategory(
    id: 'audio',
    nameAr: 'الصوت والميكروفونات',
    nameEn: 'Audio & microphones',
  ),
  ProductCategory(
    id: 'creator',
    nameAr: 'معدات صنّاع المحتوى',
    nameEn: 'Creator gear',
  ),
  ProductCategory(id: 'lighting', nameAr: 'الإضاءة', nameEn: 'Lighting'),
  ProductCategory(
    id: 'charging',
    nameAr: 'الشحن والطاقة',
    nameEn: 'Charging & power',
  ),
  ProductCategory(
    id: 'mobile',
    nameAr: 'ملحقات الهاتف',
    nameEn: 'Mobile accessories',
  ),
  ProductCategory(
    id: 'storage',
    nameAr: 'التخزين',
    nameEn: 'Storage',
    comingSoon: true,
  ),
];

const demoProducts = <Product>[
  Product(
    id: 'demo-wireless-mic',
    categoryId: 'audio',
    nameAr: 'طقم ميكروفون لاسلكي تجريبي',
    nameEn: 'Demo wireless microphone kit',
    brandAr: 'صوت تجريبي',
    brandEn: 'Sample Audio',
    descriptionAr: 'بيانات وصفية تجريبية لعرض واجهة تفاصيل المنتج.',
    descriptionEn:
        'Sample copy used only to preview the product detail layout.',
    demoPrice: 8900,
    inStock: true,
    specifications: [
      ProductSpecification(
        labelAr: 'الاتصال',
        labelEn: 'Connection',
        valueAr: 'لاسلكي تجريبي',
        valueEn: 'Demo wireless',
      ),
      ProductSpecification(
        labelAr: 'الاستخدام',
        labelEn: 'Use',
        valueAr: 'التسجيل',
        valueEn: 'Recording',
      ),
    ],
  ),
  Product(
    id: 'demo-tripod',
    categoryId: 'creator',
    nameAr: 'حامل هاتف تجريبي',
    nameEn: 'Demo phone tripod',
    brandAr: 'استوديو تجريبي',
    brandEn: 'Sample Studio',
    descriptionAr: 'وصف تجريبي قابل للاستبدال ببيانات الكتالوج الفعلية.',
    descriptionEn: 'Placeholder description for future catalog data.',
    demoPrice: 5400,
    inStock: true,
    specifications: [
      ProductSpecification(
        labelAr: 'النوع',
        labelEn: 'Type',
        valueAr: 'حامل مكتبي',
        valueEn: 'Desktop stand',
      ),
    ],
  ),
  Product(
    id: 'demo-led-light',
    categoryId: 'lighting',
    nameAr: 'مصباح LED تجريبي',
    nameEn: 'Demo LED light',
    brandAr: 'إضاءة تجريبية',
    brandEn: 'Sample Light',
    descriptionAr: 'عنصر معاينة فقط، وليس منتجًا معروضًا للبيع.',
    descriptionEn: 'Preview item only; not a real item for sale.',
    demoPrice: 4600,
    inStock: false,
    specifications: [
      ProductSpecification(
        labelAr: 'النوع',
        labelEn: 'Type',
        valueAr: 'إضاءة',
        valueEn: 'Lighting',
      ),
    ],
  ),
  Product(
    id: 'demo-fast-charger',
    categoryId: 'charging',
    nameAr: 'شاحن سريع تجريبي',
    nameEn: 'Demo fast charger',
    brandAr: 'طاقة تجريبية',
    brandEn: 'Sample Power',
    descriptionAr: 'بيانات تجريبية لا تمثل مواصفات منتج حقيقي.',
    descriptionEn: 'Demo data that does not represent a real product.',
    demoPrice: 3900,
    inStock: true,
    specifications: [
      ProductSpecification(
        labelAr: 'الطاقة',
        labelEn: 'Power',
        valueAr: 'تجريبي',
        valueEn: 'Demo',
      ),
    ],
  ),
  Product(
    id: 'demo-power-bank',
    categoryId: 'charging',
    nameAr: 'بطارية محمولة تجريبية',
    nameEn: 'Demo power bank',
    brandAr: 'طاقة تجريبية',
    brandEn: 'Sample Power',
    descriptionAr: 'بيانات مؤقتة لاستعراض وظائف السلة والشراء.',
    descriptionEn: 'Temporary data for previewing cart interactions.',
    demoPrice: 6700,
    inStock: true,
    specifications: [
      ProductSpecification(
        labelAr: 'السعة',
        labelEn: 'Capacity',
        valueAr: 'تجريبية',
        valueEn: 'Demo',
      ),
    ],
  ),
  Product(
    id: 'demo-phone-grip',
    categoryId: 'mobile',
    nameAr: 'مقبض هاتف تجريبي',
    nameEn: 'Demo phone grip',
    brandAr: 'ملحقات تجريبية',
    brandEn: 'Sample Mobile',
    descriptionAr: 'صورة المنتج ستظهر عند ربط أصل حقيقي.',
    descriptionEn: 'A real product image can be wired in later.',
    demoPrice: 1600,
    inStock: true,
    specifications: [
      ProductSpecification(
        labelAr: 'النوع',
        labelEn: 'Type',
        valueAr: 'ملحق هاتف',
        valueEn: 'Phone accessory',
      ),
    ],
  ),
  Product(
    id: 'demo-cable-set',
    categoryId: 'mobile',
    nameAr: 'مجموعة كابلات تجريبية',
    nameEn: 'Demo cable set',
    brandAr: 'ملحقات تجريبية',
    brandEn: 'Sample Mobile',
    descriptionAr: 'اسم وسعر مخزنان في مصدر بيانات العرض فقط.',
    descriptionEn: 'Name and demo price live only in the preview data source.',
    demoPrice: 1900,
    inStock: true,
    specifications: [
      ProductSpecification(
        labelAr: 'المحتويات',
        labelEn: 'Contents',
        valueAr: 'مجموعة تجريبية',
        valueEn: 'Demo set',
      ),
    ],
  ),
];
