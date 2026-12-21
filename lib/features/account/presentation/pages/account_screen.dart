import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers/app_locale_provider.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/whatsapp_service.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/demo_data_notice.dart';
import '../../../../shared/widgets/responsive_content.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    return ResponsiveContent(
      maxWidth: 760,
      padding: EdgeInsets.zero,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.large),
        children: [
          AppHeader(title: strings.account),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: DemoDataNotice(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.large),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: AppRadii.cardBorderRadius,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                    foregroundColor: AppColors.primary,
                    child: const Icon(Icons.person_outline),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  Text(
                    strings.guestTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    strings.accountGuest,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  OutlinedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.login),
                    label: Text(strings.googleSignInUnavailable),
                  ),
                  const SizedBox(height: AppSpacing.xSmall),
                  Text(
                    strings.guestDescription,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.secondaryText),
                  ),
                ],
              ),
            ),
          ),
          _AccountOption(
            icon: Icons.receipt_long_outlined,
            title: strings.myOrders,
            onTap: () => context.push('/tracking'),
          ),
          _AccountOption(
            icon: Icons.local_shipping_outlined,
            title: strings.trackOrder,
            onTap: () => context.push('/tracking'),
          ),
          _AccountOption(
            icon: Icons.favorite_border,
            title: strings.favorites,
            onTap: () => context.push('/favorites'),
          ),
          _AccountOption(
            icon: Icons.language,
            title: strings.language,
            trailing: Text(
              strings.isArabic ? strings.arabic : strings.english,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.secondaryText),
            ),
            onTap: () => _chooseLanguage(context, ref, strings),
          ),
          _AccountOption(
            icon: Icons.chat_outlined,
            title: strings.contactUs,
            onTap: () => _openWhatsApp(context, strings),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseLanguage(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(strings.arabic),
              trailing: strings.isArabic ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, 'ar'),
            ),
            ListTile(
              title: Text(strings.english),
              trailing: strings.isArabic ? null : const Icon(Icons.check),
              onTap: () => Navigator.pop(context, 'en'),
            ),
          ],
        ),
      ),
    );
    if (selected == null || !context.mounted) return;

    try {
      await ref.read(appLocaleProvider.notifier).setLocale(Locale(selected));
    } on PlatformException {
      if (context.mounted) _showMessage(context, strings.errorTitle);
    }
  }

  Future<void> _openWhatsApp(BuildContext context, AppStrings strings) async {
    if (!WhatsAppService.isConfigured) {
      _showMessage(context, strings.whatsappNotConfigured);
      return;
    }
    try {
      await WhatsAppService.open();
    } on PlatformException {
      if (context.mounted) _showMessage(context, strings.errorTitle);
    } on StateError {
      if (context.mounted) _showMessage(context, strings.errorTitle);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _AccountOption extends StatelessWidget {
  const _AccountOption({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Card(
        child: ListTile(
          leading: Icon(icon, color: AppColors.primary),
          title: Text(title),
          trailing: trailing ?? const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }
}
