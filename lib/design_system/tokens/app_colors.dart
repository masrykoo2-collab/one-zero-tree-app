import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const Color background = Color(0xFFF4F6F8);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFDFE3E8);
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryHover = Color(0xFF115E59);
  static const Color accentOnDark = Color(0xFF2DD4BF);
  static const Color primaryText = Color(0xFF121417);
  static const Color secondaryText = Color(0xFF525866);
  static const Color creatorDark = Color(0xFF181818);
  static const Color creatorCard = Color(0xFF1F1F1F);
  static const Color creatorBorder = Color(0xFF313131);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color surface = card;
  static const Color onSurface = primaryText;
  static const Color muted = secondaryText;
  static const Color outline = cardBorder;
  static const Color error = Color(0xFFB3261E);

  // Glassmorphism material (visual only, brand colours unchanged):
  // translucent white fills, a light teal-grey shiny edge and a calm
  // brand-tinted background gradient for the glass to sit on.
  static const Color glassFill = Color(0xADFFFFFF);
  static const Color glassFillStrong = Color(0xD1FFFFFF);
  static const Color glassBorder = Color(0xBFD7E4E0);
  static const Color glassBackgroundTop = Color(0xFFF6FAF9);
  static const Color glassBackgroundMid = Color(0xFFEBF3F1);

  static final ColorScheme lightScheme =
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
