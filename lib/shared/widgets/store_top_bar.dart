import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/app_locale_provider.dart';
import '../../core/localization/app_strings.dart';
import '../../design_system/components/glass_surface.dart';
import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_spacing.dart';
import 'store_logo_bytes.dart';

/// Fixed store bar shown on every page: logo (tap = home), search and
/// language toggle. One single widget, identical on every page including
/// home: same bundled logo asset, same search and language buttons.
class StoreTopBar extends ConsumerWidget {
  const StoreTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    // Same bar, same order and total height as before; only the
    // material is now a floating glass strip with real backdrop blur
    // (bounded area, one per page).
    return Padding(
      key: const ValueKey<String>('store-top-bar'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.xSmall,
        AppSpacing.medium,
        AppSpacing.xSmall,
      ),
      child: GlassSurface(
        strong: true,
        blur: 18,
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xSmall,
          vertical: AppSpacing.xSmall / 2,
        ),
        child: Row(
          children: [
            InkWell(
              key: const ValueKey<String>('store-top-bar-logo'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.go('/home'),
              child: Image.memory(
                storeLogoBytes,
                width: 53,
                height: 44,
                fit: BoxFit.contain,
              ),
            ),
            const Spacer(),
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.45),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: IconButton(
                key: const ValueKey<String>('store-top-bar-search'),
                tooltip: AppStrings.of(context).search,
                onPressed: () {
                  if (GoRouter.of(context).state.uri.path != '/search') {
                    context.push('/search');
                  }
                },
                icon: const Icon(Icons.search),
              ),
            ),
            const SizedBox(width: AppSpacing.xSmall),
            OutlinedButton.icon(
              key: const ValueKey<String>('store-top-bar-language'),
              onPressed: () => ref
                  .read(appLocaleProvider.notifier)
                  .setLocale(Locale(isArabic ? 'en' : 'ar')),
              icon: const Icon(Icons.language, size: 18),
              label: Text(isArabic ? 'English' : 'العربية'),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.45),
                foregroundColor: AppColors.primaryText,
                side: const BorderSide(color: AppColors.glassBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
