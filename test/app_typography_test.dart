import 'package:flutter_test/flutter_test.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/design_system/tokens/app_typography.dart';

void main() {
  group('AppTypography (طلب أحمد 2026-12-24)', () {
    const t = AppTypography.textTheme;

    test('الكلام التوضيحي أصغر بوضوح من العناوين والنص الأساسي', () {
      expect(t.bodyMedium!.fontSize, lessThan(t.bodyLarge!.fontSize!));
      expect(t.bodyMedium!.fontSize, lessThan(t.titleSmall!.fontSize!));
      expect(t.bodyMedium!.fontSize, lessThan(t.titleMedium!.fontSize!));
      expect(t.bodySmall!.fontSize, lessThan(t.bodyMedium!.fontSize!));
      expect(t.titleSmall!.fontSize, lessThan(t.headlineSmall!.fontSize!));
    });

    test(
      'كل الدرجات معرّفة في الثيم، من غير اعتماد على افتراضيات Material',
      () {
        final styles = [
          t.displayLarge,
          t.displayMedium,
          t.displaySmall,
          t.headlineLarge,
          t.headlineMedium,
          t.headlineSmall,
          t.titleLarge,
          t.titleMedium,
          t.titleSmall,
          t.bodyLarge,
          t.bodyMedium,
          t.bodySmall,
          t.labelLarge,
          t.labelMedium,
          t.labelSmall,
        ];
        for (final style in styles) {
          expect(style, isNotNull);
          expect(style!.fontSize, isNotNull);
          expect(style.height, isNotNull);
          // تباعد الحروف بيقطع اتصال الحروف العربية.
          expect(style.letterSpacing, 0);
        }
      },
    );

    test('ارتفاع سطر مريح للنصوص الوصفية العربية', () {
      expect(t.bodyMedium!.height, greaterThanOrEqualTo(1.65));
      expect(t.bodySmall!.height, greaterThanOrEqualTo(1.6));
    });

    test('الثيم العربي: IBM Plex Sans Arabic وhelper أصغر من الأساسي', () {
      final theme = AppTheme.lightTheme(languageCode: 'ar');
      expect(theme.textTheme.bodyMedium!.fontFamily, 'IBM Plex Sans Arabic');
      final helper = theme.inputDecorationTheme.helperStyle!;
      expect(helper.fontSize, t.bodySmall!.fontSize);
      expect(helper.fontSize, lessThan(t.bodyLarge!.fontSize!));
      final subtitle = theme.listTileTheme.subtitleTextStyle!;
      expect(subtitle.fontSize, lessThan(t.titleSmall!.fontSize!));
    });
  });
}
