import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/providers/app_locale_provider.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/whatsapp_service.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../../application/favorites_provider.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _authBusy = false;

  /// Supabase بيتهيأ في main؛ لو لسه مش مهيأ الشاشة تشتغل كضيف بدل ما تقع.
  GoTrueClient? get _auth {
    try {
      return Supabase.instance.client.auth;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final favoritesCount = ref.watch(favoritesProvider).length;
    final auth = _auth;

    return ResponsiveContent(
      maxWidth: 760,
      padding: EdgeInsets.zero,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.large),
        children: [
          AppHeader(title: strings.account),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: auth == null
                ? _buildAuthCard(context, strings, null)
                : StreamBuilder<AuthState>(
                    stream: auth.onAuthStateChange,
                    builder: (context, snapshot) {
                      final user =
                          snapshot.data?.session?.user ?? auth.currentUser;
                      return _buildAuthCard(context, strings, user);
                    },
                  ),
          ),
          const SizedBox(height: AppSpacing.small),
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
            trailing: favoritesCount == 0
                ? null
                : _CountBadge(count: favoritesCount),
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
            onTap: () => _chooseLanguage(context, strings),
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

  Widget _buildAuthCard(BuildContext context, AppStrings strings, User? user) {
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final displayName =
        (metadata['full_name'] as String?)?.trim().isNotEmpty == true
        ? metadata['full_name'] as String
        : (metadata['name'] as String?)?.trim().isNotEmpty == true
        ? metadata['name'] as String
        : user?.email;
    final avatarUrl =
        (metadata['avatar_url'] as String?) ?? (metadata['picture'] as String?);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.large),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadii.cardBorderRadius,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                foregroundColor: AppColors.primary,
                backgroundImage: avatarUrl == null || avatarUrl.isEmpty
                    ? null
                    : NetworkImage(avatarUrl),
                child: avatarUrl == null || avatarUrl.isEmpty
                    ? const Icon(Icons.person_outline, size: 28)
                    : null,
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user == null
                          ? strings.guestTitle
                          : (displayName ?? strings.account),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      user == null ? strings.accountGuest : (user.email ?? ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.secondaryText),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.medium),
          if (user == null) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _authBusy ? null : () => _signInWithGoogle(strings),
                child: _authBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'G',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xSmall),
                          Flexible(
                            child: Text(
                              strings.isArabic
                                  ? 'تسجيل الدخول بـ Google'
                                  : 'Sign in with Google',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.xSmall),
            Text(
              strings.guestDescription,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.secondaryText),
            ),
          ] else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _authBusy ? null : () => _signOut(strings),
                icon: _authBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout),
                label: Text(strings.isArabic ? 'تسجيل الخروج' : 'Sign out'),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _signInWithGoogle(AppStrings strings) async {
    final auth = _auth;
    if (auth == null) {
      _showMessage(context, strings.googleSignInUnavailable);
      return;
    }
    setState(() => _authBusy = true);
    try {
      await auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppConfig.authRedirectUrl,
      );
    } catch (_) {
      if (mounted) _showMessage(context, strings.errorTitle);
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  Future<void> _signOut(AppStrings strings) async {
    final auth = _auth;
    if (auth == null) return;
    setState(() => _authBusy = true);
    try {
      await auth.signOut();
    } catch (_) {
      if (mounted) _showMessage(context, strings.errorTitle);
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  Future<void> _chooseLanguage(BuildContext context, AppStrings strings) async {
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

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: AppRadii.pillBorderRadius,
      ),
      child: Text(
        '$count',
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
      ),
    );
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
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Card(
        child: ListTile(
          leading: Icon(icon, color: AppColors.primary),
          title: Text(title),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trailing != null) ...[
                trailing!,
                const SizedBox(width: AppSpacing.xSmall),
              ],
              Icon(isRtl ? Icons.chevron_left : Icons.chevron_right),
            ],
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
