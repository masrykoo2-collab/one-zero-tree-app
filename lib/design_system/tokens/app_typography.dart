import 'package:material_ui/material_ui.dart';

/// سلم الخطوط الموحّد للتطبيق كله (طلب أحمد 2026-12-24):
/// «الكلام التوضيحي بخط صغير وتنسيق الكلام والفونت عربي واضح».
///
/// الفونت العربي: IBM Plex Sans Arabic مضمّن أصلًا في المشروع
/// (assets/fonts، أوزان 400/500/600/700) وهو عربي واضح ومقروء،
/// فاتحسّنت الدرجات والأوزان بس من غير فونت أو dependency جديد.
/// الإنجليزي Geist Sans، وكل واحد fallback للتاني عشان النصوص
/// المخلوطة (عربي + إنجليزي في نفس السطر) تطلع مظبوطة.
///
/// الدرجات ثابتة هنا في الثيم بدل تعديلات متفرقة في الشاشات:
/// - العناوين: headline*/title* (22–30 للعناوين الكبيرة، 15–16 لعناوين
///   الكروت والأقسام) بأوزان 600–700.
/// - الكلام الأساسي: bodyLarge ‏15.
/// - الكلام التوضيحي/الوصفي (descriptions, helper text, captions،
///   نصوص الشرح): bodyMedium ‏13 وbodySmall ‏11.5 — أصغر بوضوح من
///   العناوين والنص الأساسي، وغالبًا بيتلوّن secondaryText في الشاشات.
/// - الليبلز: labelLarge ‏14 للأزرار، labelMedium ‏12، labelSmall ‏11.
///
/// تنسيق عربي سليم: letterSpacing صفر في كل الدرجات (التباعد بين
/// الحروف بيقطع اتصال الحروف العربية)، وارتفاع سطر مريح (1.65–1.7
/// للنصوص الوصفية) عشان التشكيل والنقط ما تتقصش.
abstract final class AppTypography {
  static const String arabicFontFamily = 'IBM Plex Sans Arabic';
  static const String englishFontFamily = 'Geist Sans';

  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 52,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    displayMedium: TextStyle(
      fontSize: 40,
      height: 1.25,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    displaySmall: TextStyle(
      fontSize: 34,
      height: 1.3,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    headlineLarge: TextStyle(
      fontSize: 30,
      height: 1.35,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      height: 1.4,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    ),
    headlineSmall: TextStyle(
      fontSize: 22,
      height: 1.45,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      height: 1.45,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      height: 1.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    ),
    titleSmall: TextStyle(
      fontSize: 15,
      height: 1.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    ),
    // النص الأساسي المقروء.
    bodyLarge: TextStyle(
      fontSize: 15,
      height: 1.7,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    ),
    // الكلام التوضيحي/الوصفي الأساسي: وصف منتج، شرح، helper text.
    bodyMedium: TextStyle(
      fontSize: 13,
      height: 1.7,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    ),
    // captions ونصوص مساعدة صغيرة.
    bodySmall: TextStyle(
      fontSize: 11.5,
      height: 1.65,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      height: 1.45,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      height: 1.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      height: 1.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
    ),
  );
}
