import 'package:flutter/widgets.dart';

/// عرض شحن متوقع من التطبيق بنفس قواعد السيرفر: السعر بالجنيه
/// ومدة التسليم بالساعات لو مذكورة. السعر النهائي بيتحسب على
/// السيرفر من المحافظة/المنطقة، ومفيش شحن مجاني مهما كان
/// إجمالي الطلب، ومفيش حساب وزن للعميل.
class ShippingQuote {
  const ShippingQuote({required this.feeEgp, this.deliveryHours});

  final int feeEgp;

  /// null = مدة التسليم مش مذكورة، فما بنعرضش مدة مخترعة.
  final int? deliveryHours;

  String? deliveryLabel(bool isArabic) {
    final hours = deliveryHours;
    if (hours == null) return null;
    if (hours == 96) {
      return isArabic ? 'خلال 4 أيام' : 'within 4 days';
    }
    return isArabic ? 'خلال $hours ساعة' : 'within $hours hours';
  }
}

abstract final class AppConfig {
  static const String appName = 'One Zero Three';
  static const Locale defaultLocale = Locale('ar');
  static const List<Locale> supportedLocales = [Locale('ar'), Locale('en')];

  /// Store WhatsApp (same number as the website).
  static const String whatsappNumber = String.fromEnvironment(
    'WHATSAPP_NUMBER',
    defaultValue: '201094885643',
  );

  /// Same Supabase project as the website (one catalog, one dashboard).
  /// The publishable key is public by design; RLS is the protection.
  static const String supabaseUrl = 'https://qevayiwzcplronhtmuhx.supabase.co';
  static const String supabasePublishableKey =
      'sb_publishable_jH1WrVZvVaNFIJGCMC7q6A_JEHo8NWb';

  static const String websiteBaseUrl = 'https://wan-zero-three.vercel.app';

  /// Deep link for Google sign-in. Must also be added to Supabase Auth
  /// redirect URLs for the main project.
  static const String authRedirectUrl = 'com.onezerothree.app://login-callback';

  /// أسعار RN Express في مكان واحد كما قائمة الشركة دون هامش،
  /// ومفيش شحن مجاني خالص ومفيش حساب وزن للعميل. التطبيق يعرض
  /// المتوقع بنفس القواعد، والسعر النهائي يتحسب على السيرفر من
  /// المحافظة/المنطقة — أي تعديل هنا لازم يقابله نفس التعديل في
  /// السيرفر/RPC قبل الباتش.

  /// قوائم وسط/أطراف القاهرة والجيزة مطابقة حرفيًا للسيرفر
  /// (wan-zero-three-vontex/src/lib/commerce/shipping.ts و0015) —
  /// سياسة الإدخال في السيرفر بترفض الطلب لو سعر الشحن اختلف،
  /// فأي تعديل هنا لازم يقابله نفس التعديل هناك. أي منطقة
  /// قاهرة/جيزة مش في قائمة الوسط تتحسب أطراف (75/80) زي
  /// السيرفر بالظبط، مش null.
  static const Set<String> centerCairoAreas = {
    'مدينة نصر',
    'مصر الجديدة',
    'المعادي',
    'شبرا',
    'السيدة زينب',
    'الجمالية',
    'الدرب الأحمر',
    'الخليفة',
    'المقطم',
    'البساتين',
    'دار السلام',
    'عين شمس',
    'المطرية',
    'الزيتون',
    'حدائق القبة',
    'الوايلي',
    'باب الشعرية',
    'الأزبكية',
    'عابدين',
    'قصر النيل',
    'الزمالك',
    'بولاق',
    'روض الفرج',
    'الساحل',
    'الشرابية',
    'الزاوية الحمراء',
    'النزهة',
    'منشأة ناصر',
    'وسط البلد',
  };

  static const Set<String> outskirtsCairoAreas = {
    'حلوان',
    'المرج',
    'السلام أول',
    'السلام ثان',
    'التجمع الأول',
    'التجمع الخامس',
    'القطامية',
    'مدينة بدر',
    'الشروق',
    'العاصمة الإدارية',
    '15 مايو',
    'التبين',
  };

  static const Set<String> centerGizaAreas = {
    'الجيزة',
    'الدقي',
    'المهندسين',
    'العجوزة',
    'إمبابة',
    'الوراق',
    'بولاق الدكرور',
    'العمرانية',
    'الطالبية',
    'الهرم',
    'فيصل',
    'بشتيل',
    'أرض اللواء',
    'المنيب',
  };

  static const Set<String> outskirtsGizaAreas = {
    'حدائق الأهرام',
    'الشيخ زايد',
    '6 أكتوبر',
    'حدائق أكتوبر',
    'كرداسة',
    'أبو النمرس',
    'الحوامدية',
    'البدرشين',
    'العياط',
    'الصف',
    'أطفيح',
    'منشأة القناطر',
    'أوسيم',
    'سقارة',
  };

  /// أسعار المحافظات اللي سعرها واحد لكل مناطقها.
  /// القاهرة والجيزة بيتحسبوا بالمنطقة فوق.
  static const Map<String, ShippingQuote> shippingByGovernorate = {
    'الإسكندرية': ShippingQuote(feeEgp: 95, deliveryHours: 48),
    'القليوبية': ShippingQuote(feeEgp: 95, deliveryHours: 48),
    'الدقهلية': ShippingQuote(feeEgp: 95, deliveryHours: 48),
    'الغربية': ShippingQuote(feeEgp: 95, deliveryHours: 48),
    'الشرقية': ShippingQuote(feeEgp: 95, deliveryHours: 48),
    'البحيرة': ShippingQuote(feeEgp: 95, deliveryHours: 48),
    'كفر الشيخ': ShippingQuote(feeEgp: 95, deliveryHours: 48),
    'المنوفية': ShippingQuote(feeEgp: 95, deliveryHours: 48),
    'السويس': ShippingQuote(feeEgp: 100, deliveryHours: 48),
    'الإسماعيلية': ShippingQuote(feeEgp: 100, deliveryHours: 48),
    'بورسعيد': ShippingQuote(feeEgp: 100, deliveryHours: 48),
    'دمياط': ShippingQuote(feeEgp: 100, deliveryHours: 48),
    'الفيوم': ShippingQuote(feeEgp: 110, deliveryHours: 72),
    'بني سويف': ShippingQuote(feeEgp: 110, deliveryHours: 72),
    'المنيا': ShippingQuote(feeEgp: 110, deliveryHours: 72),
    'أسيوط': ShippingQuote(feeEgp: 115, deliveryHours: 72),
    'سوهاج': ShippingQuote(feeEgp: 115, deliveryHours: 72),
    'قنا': ShippingQuote(feeEgp: 115, deliveryHours: 72),
    'الأقصر': ShippingQuote(feeEgp: 115, deliveryHours: 72),
    'أسوان': ShippingQuote(feeEgp: 115, deliveryHours: 72),
    'البحر الأحمر': ShippingQuote(feeEgp: 160, deliveryHours: 96),
    'جنوب سيناء': ShippingQuote(feeEgp: 160, deliveryHours: 96),
    // قرار أحمد: 150 جنيه، ومدة التسليم غير مذكورة فتفضل null.
    'شمال سيناء': ShippingQuote(feeEgp: 150),
    'الوادي الجديد': ShippingQuote(feeEgp: 150),
    'مطروح': ShippingQuote(feeEgp: 150),
  };

  /// عرض الشحن المتوقع بعد اختيار المحافظة والمنطقة معًا.
  /// null = الاختيار ناقص أو محافظة غير معروفة، ومفيش إتمام
  /// بسعر مخترع. منطقة قاهرة/جيزة غير الوسط = أطراف زي السيرفر.
  static ShippingQuote? shippingQuoteFor({String? governorate, String? area}) {
    final gov = governorate?.trim() ?? '';
    final selectedArea = area?.trim() ?? '';
    if (gov.isEmpty || selectedArea.isEmpty) return null;

    // مناطق بسعر خاص يكسب سعر المحافظة.
    if ((gov == 'السويس' && selectedArea == 'العين السخنة') ||
        (gov == 'البحر الأحمر' && selectedArea == 'الغردقة')) {
      return const ShippingQuote(feeEgp: 160, deliveryHours: 96);
    }
    if (gov == 'القاهرة') {
      return ShippingQuote(
        feeEgp: centerCairoAreas.contains(selectedArea) ? 70 : 75,
        deliveryHours: 48,
      );
    }
    if (gov == 'الجيزة') {
      return ShippingQuote(
        feeEgp: centerGizaAreas.contains(selectedArea) ? 70 : 80,
        deliveryHours: 48,
      );
    }
    return shippingByGovernorate[gov];
  }

  static int? selectedShippingFeeEgp({String? governorate, String? area}) =>
      shippingQuoteFor(governorate: governorate, area: area)?.feeEgp;

  static String absoluteImageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return '$websiteBaseUrl$url';
  }
}
