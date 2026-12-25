import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

abstract final class AppTheme {
  static ThemeData darkTheme({required String languageCode}) =>
      _theme(languageCode: languageCode, dark: true);

  static ThemeData lightTheme({required String languageCode}) =>
      _theme(languageCode: languageCode, dark: false);

  static ThemeData _theme({required String languageCode, required bool dark}) {
    final fontFamily = languageCode == 'ar'
        ? AppTypography.arabicFontFamily
        : AppTypography.englishFontFamily;

    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: dark ? AppColors.darkScheme : AppColors.lightScheme,
      // Transparent so the glass background gradient (GlassBackground in
      // the app builder) shows through every page.
      scaffoldBackgroundColor: Colors.transparent,
      fontFamily: fontFamily,
      // النصوص المخلوطة عربي/إنجليزي: الفونت التاني fallback.
      fontFamilyFallback: [
        languageCode == 'ar'
            ? AppTypography.englishFontFamily
            : AppTypography.arabicFontFamily,
      ],
      textTheme: AppTypography.textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: AppColors.primaryText,
        displayColor: AppColors.primaryText,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.primaryText,
        elevation: 0,
        centerTitle: false,
      ),
      // Glass cards: translucent fill, shiny edge, soft shadow. No
      // BackdropFilter here — cards repeat in long lists, so the glass
      // read comes from translucency over the background gradient.
      cardTheme: CardThemeData(
        color: AppColors.glassFill,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0x140F766E),
        margin: EdgeInsets.zero,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.cardBorderRadius,
          side: BorderSide(color: AppColors.glassBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadii.buttonBorderRadius,
          ),
        ),
      ),
      // الكلام التوضيحي في الحقول (helper/hint) أصغر من النص الأساسي،
      // من درجات الثيم الثابتة. Sign In Flo ليه decoration خاص بيه
      // ومش بيتأثر بده.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.glassFill,
        labelStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.secondaryText,
        ),
        floatingLabelStyle: AppTypography.textTheme.bodySmall?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.primary,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.secondaryText,
        ),
        helperStyle: AppTypography.textTheme.bodySmall?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.secondaryText,
        ),
        errorStyle: AppTypography.textTheme.bodySmall?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.error,
        ),
        contentPadding: const EdgeInsets.all(AppSpacing.medium),
        border: OutlineInputBorder(
          borderRadius: AppRadii.inputBorderRadius,
          borderSide: BorderSide(color: AppColors.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.inputBorderRadius,
          borderSide: BorderSide(color: AppColors.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.inputBorderRadius,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      // عنوان الليستة واضح، والوصف اللي تحته (subtitle) صغير وهادي.
      listTileTheme: ListTileThemeData(
        titleTextStyle: AppTypography.textTheme.titleSmall?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.primaryText,
        ),
        subtitleTextStyle: AppTypography.textTheme.bodySmall?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.secondaryText,
        ),
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: AppTypography.textTheme.titleLarge?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.primaryText,
        ),
        contentTextStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.secondaryText,
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: AppTypography.textTheme.labelMedium?.copyWith(
          fontFamily: fontFamily,
          color: AppColors.primaryText,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.cardBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
