import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  /// بيتبدل من جذر التطبيق مع وضع الليلي/الفاتح.
  static bool isDark = false;
  static Color get background => Color(isDark ? 0xFF0B1210 : 0xFFF4F6F8);
  static Color get card => Color(isDark ? 0xFF16201D : 0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFDFE3E8);
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryHover = Color(0xFF115E59);
  static const Color accentOnDark = Color(0xFF2DD4BF);
  static Color get primaryText => Color(isDark ? 0xFFF2F5F4 : 0xFF121417);
  static Color get secondaryText => Color(isDark ? 0xFFB7C2BE : 0xFF525866);
  static const Color creatorDark = Color(0xFF181818);
  static const Color creatorCard = Color(0xFF1F1F1F);
  static const Color creatorBorder = Color(0xFF313131);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static Color get surface => card;
  static Color get onSurface => primaryText;
  static Color get muted => secondaryText;
  static const Color outline = cardBorder;
  static const Color error = Color(0xFFB3261E);

  // Glassmorphism material (visual only, brand colours unchanged):
  // translucent white fills, a light teal-grey shiny edge and a calm
  // brand-tinted background gradient for the glass to sit on.
  static Color get glassFill => Color(isDark ? 0xAD1B2925 : 0xADFFFFFF);
  static Color get glassFillStrong => Color(isDark ? 0xD11B2925 : 0xD1FFFFFF);
  static Color get glassBorder => Color(isDark ? 0xBF2E4A44 : 0xBFD7E4E0);
  static Color get glassBackgroundTop => Color(isDark ? 0xFF0E1714 : 0xFFF6FAF9);
  static Color get glassBackgroundMid => Color(isDark ? 0xFF101B17 : 0xFFEBF3F1);

  static ColorScheme get darkScheme =>
      ColorScheme.fromSeed(seedColor: primary, brightness: Brightness.dark)
          .copyWith(primary: accentOnDark, onPrimary: const Color(0xFF06231F),
              surface: card, onSurface: primaryText, error: error,
              outline: glassBorder, outlineVariant: glassBorder,
              surfaceContainerLowest: card, surfaceContainer: background);

  static ColorScheme get lightScheme =>
      ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
      ).copyWith(
        primary: primary,
        onPrimary: onPrimary,
        secondary: primaryHover,
        surface: surface,
        onSurface: onSurface,
        error: error,
        outline: outline,
        outlineVariant: cardBorder,
        surfaceContainerLowest: card,
        surfaceContainer: background,
      );
}
