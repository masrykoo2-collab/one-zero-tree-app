import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/providers/app_theme_provider.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/whatsapp_service.dart';
import '../../../../design_system/components/glass_surface.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/flow_button.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../../application/account_models.dart';
import '../../application/auth_service.dart';
import '../../application/favorites_provider.dart';
import '../../data/egypt_locations.dart';

/// صفحة الحساب (ترتيب أحمد 2026-12-24):
/// - قبل الدخول: صفحة تسجيل الدخول/إنشاء الحساب (Sign In Flo) بس،
///   وتحتها مفيش أي حاجة تخص الطلبات أو المفضلة أو المحفظة.
/// - بعد الدخول: الصورة، والاسم ورقم الموبايل تحتها، وأزرار
///   طلباتي / المفضلة / المحفظة / إعدادات الحساب — كل حاجة في صفحتها،
///   ومفيش قسم عناوين هنا إطلاقًا.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final stream = AuthService.authChanges;

    return ResponsiveContent(
      maxWidth: 760,
      padding: EdgeInsets.zero,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.large),
        children: [
          AppHeader(title: strings.account),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: stream == null
                ? _AuthForms(strings: strings)
                : StreamBuilder<AuthState>(
                    stream: stream,
                    builder: (context, snapshot) {
                      final user =
                          snapshot.data?.session?.user ??
                          AuthService.currentUser;
                      return user == null
                          ? _AuthForms(strings: strings)
                          : _AccountHome(strings: strings, user: user);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// واجهة صفحة الحساب بعد الدخول: الصورة، الاسم ورقم الموبايل تحتها،
/// وأزرار الصفحات الأربع بس.
class AccountHomeView extends StatelessWidget {
  const AccountHomeView({
    super.key,
    required this.strings,
    required this.name,
    required this.phone,
    required this.avatarUrl,
    required this.favoritesCount,
    required this.onOrders,
    required this.onFavorites,
    required this.onWallet,
    required this.onSettings,
  });

  final AppStrings strings;
  final String name;
  final String phone;
  final String avatarUrl;
  final int favoritesCount;
  final VoidCallback onOrders;
  final VoidCallback onFavorites;
  final VoidCallback onWallet;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final ar = strings.isArabic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Profile hero card: the one account surface with real blur.
        GlassSurface(
          strong: true,
          blur: 16,
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            children: [
              // الصورة الشخصية للعرض فقط (تتغير من الموقع).
              CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                foregroundColor: AppColors.primary,
                backgroundImage: avatarUrl.isEmpty
                    ? null
                    : NetworkImage(avatarUrl),
                child: avatarUrl.isEmpty
                    ? const Icon(Icons.person_outline, size: 44)
                    : null,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (phone.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xSmall / 2),
                Text(
                  phone,
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.secondaryText),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        _AccountOption(
          icon: Icons.receipt_long_outlined,
          title: strings.myOrders,
          onTap: onOrders,
        ),
        _AccountOption(
          icon: Icons.favorite_border,
          title: strings.favorites,
          trailing: favoritesCount == 0
              ? null
              : _CountBadge(count: favoritesCount),
          onTap: onFavorites,
        ),
        _AccountOption(
          icon: Icons.account_balance_wallet_outlined,
          title: ar ? 'المحفظة' : 'Wallet',
          onTap: onWallet,
        ),
        _AccountOption(
          icon: Icons.settings_outlined,
          title: ar ? 'إعدادات الحساب' : 'Account settings',
          onTap: onSettings,
        ),
      ],
    );
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

BoxDecoration _cardDecoration() => glassDecoration();

/// نماذج الدخول وإنشاء الحساب + Google/Facebook + نسيت الباسورد.
class _AuthForms extends StatefulWidget {
  const _AuthForms({required this.strings});

  final AppStrings strings;

  @override
  State<_AuthForms> createState() => _AuthFormsState();
}

class _AuthFormsState extends State<_AuthForms> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignUp = false;
  bool _busy = false;
  bool _showPassword = false;
  bool _rememberMe = false;
  String? _governorate;
  String? _area;

  bool get _ar => widget.strings.isArabic;
  String _t(String ar, String en) => _ar ? ar : en;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Sign In Flo design (same as the website, 21st.dev/@lovesickfromthe6ix),
  // kept exactly as supplied — same layout, colours and animation — with
  // Arabic text, RTL mirroring, and the app's real auth functions wired in.
  static const _floBg = Color(0xFFFFFFFF);
  static const _floFg = Color(0xFF09090B);
  static const _floPrimary = Color(0xFF18181B);
  static const _floMuted = Color(0xFF71717A);
  static const _floBorder = Color(0xFFE4E4E7);

  InputDecoration _floDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _floMuted, fontSize: 14),
      floatingLabelStyle: const TextStyle(
        color: _floPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(icon, size: 18, color: _floMuted),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _floBg,
      contentPadding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
      border: border(_floBorder),
      enabledBorder: border(_floBorder),
      focusedBorder: border(_floBorder),
      errorBorder: border(const Color(0xFFDC2626)),
      focusedErrorBorder: border(const Color(0xFFDC2626)),
    );
  }

  Widget _floField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    bool obscureText = false,
    Widget? suffixIcon,
    ValueChanged<String>? onFieldSubmitted,
  }) {
    return TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      onFieldSubmitted: onFieldSubmitted,
      style: const TextStyle(color: _floFg, fontSize: 16),
      cursorColor: _floPrimary,
      decoration: _floDecoration(
        label: label,
        icon: icon,
        suffixIcon: suffixIcon,
      ),
    );
  }

  Widget _floPasswordField({required String label}) {
    return _floField(
      controller: _passwordController,
      label: label,
      icon: Icons.lock_outline,
      obscureText: !_showPassword,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _submit(),
      suffixIcon: IconButton(
        icon: Icon(
          _showPassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 18,
          color: _floMuted,
        ),
        onPressed: () => setState(() => _showPassword = !_showPassword),
      ),
      validator: (value) => (value?.length ?? 0) < 6
          ? _t(
              'الباسورد 6 حروف/أرقام على الأقل',
              'Password must be at least 6 characters',
            )
          : null,
    );
  }

  Widget _floDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required ValueChanged<String?>? onChanged,
    required String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _floMuted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          key: ValueKey('$label-$value-${items.length}'),
          initialValue: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: const TextStyle(color: _floMuted, fontSize: 14),
          ),
          style: const TextStyle(color: _floFg, fontSize: 14),
          iconEnabledColor: _floMuted,
          items: [
            for (final item in items)
              DropdownMenuItem(value: item, child: Text(item)),
          ],
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(
            filled: true,
            fillColor: _floBg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _floBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _floBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _floBorder),
            ),
          ),
        ),
      ],
    );
  }

  Widget _floSubmitButton(String label) {
    return FlowButton(
      label: label,
      isLoading: _busy,
      onPressed: _busy ? null : _submit,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: _floBg,
        padding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            const Positioned.fill(child: _FloParticles()),
            Form(
              key: _formKey,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: _floBg.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _floBorder),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 50,
                        offset: Offset(0, 25),
                        spreadRadius: -12,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _floPrimary.withValues(alpha: 0.1),
                          ),
                          child: const Icon(
                            Icons.person_outline,
                            size: 32,
                            color: _floPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isSignUp
                            ? _t('إنشاء حساب', 'Create Account')
                            : _t('أهلًا بعودتك', 'Welcome Back'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _floFg,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isSignUp
                            ? _t('سجّل عشان تبدأ', 'Sign up to get started')
                            : _t('سجّل دخول عشان تكمل', 'Sign in to continue'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _floMuted),
                      ),
                      const SizedBox(height: 32),
                      if (_isSignUp) ...[
                        _floField(
                          controller: _nameController,
                          label: _t('الاسم بالكامل', 'Full Name'),
                          icon: Icons.person_outline,
                          textInputAction: TextInputAction.next,
                          validator: (value) => (value?.trim().length ?? 0) < 3
                              ? _t('اكتب اسمك كامل', 'Enter your full name')
                              : null,
                        ),
                        const SizedBox(height: 24),
                        _floField(
                          controller: _phoneController,
                          label: _t('رقم الموبايل', 'Mobile number'),
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              normalizeEgyptianPhone(value ?? '') == null
                              ? _t(
                                  'اكتب رقم موبايل مصري صحيح (11 رقم يبدأ بـ01)',
                                  'Enter a valid Egyptian mobile (11 digits starting with 01)',
                                )
                              : null,
                        ),
                        const SizedBox(height: 24),
                        _floField(
                          controller: _emailController,
                          label: _t('الإيميل', 'Email Address'),
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: (value) => looksLikeEmail(value ?? '')
                              ? null
                              : _t('اكتب إيميل صحيح', 'Enter a valid email'),
                        ),
                        const SizedBox(height: 24),
                        _floPasswordField(
                          label: _t('كلمة السر (6 حروف على الأقل)', 'Password'),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _floDropdown(
                                label: _t('المحافظة', 'Governorate'),
                                hint: _t(
                                  'اختار المحافظة',
                                  'Choose governorate',
                                ),
                                value: _governorate,
                                items: EgyptLocations.names,
                                onChanged: _busy
                                    ? null
                                    : (value) => setState(() {
                                        _governorate = value;
                                        _area = null;
                                      }),
                                validator: (value) => value == null
                                    ? _t(
                                        'اختار المحافظة',
                                        'Choose your governorate',
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _floDropdown(
                                label: _t('المنطقة', 'Area'),
                                hint: _t('اختار المنطقة', 'Choose area'),
                                value: _area,
                                items: EgyptLocations.areasOf(_governorate),
                                onChanged: _busy || _governorate == null
                                    ? null
                                    : (value) => setState(() => _area = value),
                                validator: (value) => value == null
                                    ? _t('اختار المنطقة', 'Choose your area')
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _floSubmitButton(_t('إنشاء حساب', 'Create Account')),
                      ] else ...[
                        _floField(
                          controller: _identifierController,
                          label: _t('الإيميل أو رقم الموبايل', 'Email Address'),
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            final v = value?.trim() ?? '';
                            if (looksLikeEmail(v) ||
                                normalizeEgyptianPhone(v) != null) {
                              return null;
                            }
                            return _t(
                              'اكتب إيميل صحيح أو رقم موبايل مصري صحيح',
                              'Enter a valid email or Egyptian mobile number',
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        _floPasswordField(label: _t('كلمة السر', 'Password')),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _rememberMe = !_rememberMe),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: _rememberMe,
                                        activeColor: _floPrimary,
                                        side: const BorderSide(
                                          color: _floBorder,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        onChanged: (value) => setState(
                                          () => _rememberMe = value ?? false,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _t('افتكرني', 'Remember me'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: _floMuted,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Flexible(
                              child: TextButton(
                                onPressed: _busy ? null : _forgotPassword,
                                style: TextButton.styleFrom(
                                  foregroundColor: _floPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  _t('نسيت كلمة السر؟', 'Forgot password?'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _floSubmitButton(_t('تسجيل الدخول', 'Sign In')),
                      ],
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          const Expanded(
                            child: Divider(color: _floBorder, height: 1),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              _t('أو كمل بـ', 'Or continue with'),
                              style: const TextStyle(
                                color: _floMuted,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const Expanded(
                            child: Divider(color: _floBorder, height: 1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _FloSocialButton(
                              label: _t(
                                'الدخول بـ Google',
                                'Continue with Google',
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _social(isGoogle: true),
                              child: const Text(
                                'G',
                                style: TextStyle(
                                  color: _floFg,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _FloSocialButton(
                              label: _t(
                                'الدخول بـ Facebook',
                                'Continue with Facebook',
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _social(isGoogle: false),
                              child: const Icon(
                                Icons.facebook,
                                size: 20,
                                color: _floFg,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _isSignUp
                                ? _t(
                                    'عندك حساب بالفعل؟',
                                    'Already have an account?',
                                  )
                                : _t(
                                    'ما عندكش حساب؟',
                                    "Don't have an account?",
                                  ),
                            style: const TextStyle(
                              color: _floMuted,
                              fontSize: 14,
                            ),
                          ),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() => _isSignUp = !_isSignUp),
                            style: TextButton.styleFrom(
                              foregroundColor: _floPrimary,
                            ),
                            child: Text(
                              _isSignUp
                                  ? _t('سجّل دخول', 'Sign in')
                                  : _t('إنشاء حساب', 'Sign up'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _t(
                          'تقدر تكمل الشراء كضيف من غير حساب، وتتبع طلبك برقم الطلب والتليفون.',
                          'You can also check out as a guest and track your order with its reference and phone.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _floMuted,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      if (_isSignUp) {
        final signedIn = await AuthService.signUp(
          fullName: _nameController.text,
          phone: normalizeEgyptianPhone(_phoneController.text)!,
          email: _emailController.text,
          password: _passwordController.text,
          governorate: _governorate!,
          area: _area!,
        );
        if (!mounted) return;
        _showMessage(
          context,
          signedIn
              ? _t('تم إنشاء حسابك، أهلًا بيك!', 'Account created, welcome!')
              : _t(
                  'تم إنشاء الحساب. أكد إيميلك من الرسالة اللي وصلتك وبعدين سجل دخول.',
                  'Account created. Confirm your email, then sign in.',
                ),
        );
        if (!signedIn) setState(() => _isSignUp = false);
      } else {
        await AuthService.signIn(
          identifier: _identifierController.text,
          password: _passwordController.text,
        );
        if (mounted) {
          _showMessage(context, _t('أهلًا بيك!', 'Welcome back!'));
        }
      }
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(context, e.message(_ar));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _social({required bool isGoogle}) async {
    setState(() => _busy = true);
    try {
      if (isGoogle) {
        await AuthService.signInWithGoogle();
      } else {
        await AuthService.signInWithFacebook();
      }
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(context, e.message(_ar));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Forgot-password is disabled until a verified sending domain/email
  // service is ready (owner decision 2026-12-23): the button only shows
  // «الخدمة غير متاحة حاليًا» and never sends a code. Flip to true once
  // custom SMTP + the OTP template are live.
  static const bool _forgotPasswordEnabled = false;

  Future<void> _forgotPassword() async {
    if (!_forgotPasswordEnabled) {
      _showMessage(
        context,
        _t('الخدمة غير متاحة حاليًا', 'This service is currently unavailable'),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ForgotPasswordSheet(strings: widget.strings),
    );
  }
}

/// نسيت الباسورد: إيميل → كود OTP على الإيميل → كود + باسورد جديد.
class _ForgotPasswordSheet extends StatefulWidget {
  const _ForgotPasswordSheet({required this.strings});

  final AppStrings strings;

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _codeSent = false;
  bool _busy = false;

  bool get _ar => widget.strings.isArabic;
  String _t(String ar, String en) => _ar ? ar : en;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.large,
          right: AppSpacing.large,
          top: AppSpacing.large,
          bottom: AppSpacing.large + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Form(
          key: _formKey,
          // الشيت يسكرول مع الكيبورد بدل ما الحقول تختفي وراه.
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _t('نسيت الباسورد', 'Forgot password'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                _codeSent
                    ? _t(
                        'بعتنا كود على إيميلك، اكتبه هنا وحط باسورد جديد.',
                        'We sent a code to your email. Enter it and set a new password.',
                      )
                    : _t(
                        'اكتب إيميلك وهنبعتلك كود تأكيد عليه.',
                        'Enter your email and we will send you a code.',
                      ),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.secondaryText),
              ),
              const SizedBox(height: AppSpacing.medium),
              TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                enabled: !_codeSent,
                decoration: InputDecoration(
                  labelText: _t('الإيميل', 'Email'),
                  prefixIcon: const Icon(Icons.mail_outline),
                ),
                validator: (value) => looksLikeEmail(value ?? '')
                    ? null
                    : _t('اكتب إيميل صحيح', 'Enter a valid email'),
              ),
              if (_codeSent) ...[
                const SizedBox(height: AppSpacing.small),
                TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    labelText: _t('كود التأكيد', 'Verification code'),
                    prefixIcon: const Icon(Icons.pin_outlined),
                  ),
                  validator: (value) => (value?.trim().length ?? 0) < 4
                      ? _t(
                          'اكتب الكود اللي وصلك',
                          'Enter the code you received',
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.small),
                TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: _t('الباسورد الجديد', 'New password'),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  validator: (value) => (value?.length ?? 0) < 6
                      ? _t(
                          'الباسورد 6 حروف/أرقام على الأقل',
                          'Password must be at least 6 characters',
                        )
                      : null,
                ),
              ],
              const SizedBox(height: AppSpacing.medium),
              FlowButton(
                label: _codeSent
                    ? _t('تأكيد وتغيير الباسورد', 'Confirm & reset')
                    : _t('إرسال الكود', 'Send code'),
                isLoading: _busy,
                onPressed: _busy ? null : _submit,
              ),
              if (_codeSent)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _codeSent = false;
                          _codeController.clear();
                        }),
                  child: Text(_t('إرسال كود جديد', 'Send a new code')),
                ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      if (!_codeSent) {
        await AuthService.sendPasswordResetCode(_emailController.text);
        if (!mounted) return;
        setState(() => _codeSent = true);
        _showMessage(
          context,
          _t(
            'لو الإيميل مسجل عندنا، هيوصلك كود دلوقتي.',
            'If this email is registered, a code is on its way.',
          ),
        );
      } else {
        await AuthService.resetPasswordWithCode(
          email: _emailController.text,
          code: _codeController.text,
          newPassword: _passwordController.text,
        );
        if (!mounted) return;
        Navigator.pop(context);
        _showMessage(
          context,
          _t(
            'تم تغيير الباسورد، انت داخل حسابك دلوقتي.',
            'Password changed, you are signed in now.',
          ),
        );
      }
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(context, e.message(_ar));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// تحميل بيانات صفحة الحساب (الاسم/الرقم/الصورة بس) وعرضها.
class _AccountHome extends ConsumerStatefulWidget {
  const _AccountHome({required this.strings, required this.user});

  final AppStrings strings;
  final User user;

  @override
  ConsumerState<_AccountHome> createState() => _AccountHomeState();
}

class _AccountHomeState extends ConsumerState<_AccountHome> {
  late Future<_ProfileData> _data = _loadProfileData(widget.user);

  @override
  Widget build(BuildContext context) {
    final favoritesCount = ref.watch(favoritesProvider).length;
    return FutureBuilder<_ProfileData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final name = (data?.name.isNotEmpty ?? false)
            ? data!.name
            : (widget.user.email ?? widget.strings.account);
        return AccountHomeView(
          strings: widget.strings,
          name: name,
          phone: data?.phone ?? '',
          avatarUrl: data?.avatarUrl ?? '',
          favoritesCount: favoritesCount,
          onOrders: () => context.push('/tracking'),
          onFavorites: () => context.push('/favorites'),
          onWallet: () => context.push('/wallet'),
          onSettings: () async {
            await context.push('/account/settings');
            // البيانات ممكن تكون اتغيرت في الإعدادات.
            if (mounted) {
              setState(() => _data = _loadProfileData(widget.user));
            }
          },
        );
      },
    );
  }
}

/// بيانات العميل من user_metadata وprofiles (الاسم/الرقم/المحافظة/
/// المنطقة/الصورة) — من غير طلبات ولا عناوين.
Future<_ProfileData> _loadProfileData(User user) async {
  final meta = user.userMetadata ?? const <String, dynamic>{};
  String metaText(String key) => (meta[key] as String?)?.trim() ?? '';
  var name = metaText('full_name').isNotEmpty
      ? metaText('full_name')
      : metaText('name');
  var phone = metaText('phone');
  var governorate = metaText('governorate');
  var area = metaText('area');
  var avatarUrl = metaText('avatar_url').isNotEmpty
      ? metaText('avatar_url')
      : metaText('picture');
  final profile = await AuthService.fetchProfile(user.id);
  if (name.isEmpty) name = (profile?['full_name'] as String?)?.trim() ?? '';
  if (phone.isEmpty) phone = (profile?['phone'] as String?)?.trim() ?? '';
  if (governorate.isEmpty) {
    governorate = (profile?['governorate'] as String?)?.trim() ?? '';
  }
  if (area.isEmpty) area = (profile?['area'] as String?)?.trim() ?? '';
  if (avatarUrl.isEmpty) {
    avatarUrl = (profile?['avatar_url'] as String?)?.trim() ?? '';
  }
  return _ProfileData(
    name: name,
    phone: phone,
    governorate: governorate,
    area: area,
    avatarUrl: avatarUrl,
  );
}

/// إعدادات الحساب (صفحة منفصلة): تغيير الاسم، الصورة للعرض فقط،
/// تغيير الرقم والبريد، إضافة عنوان افتراضي/تغيير العنوان،
/// حذف الحساب، وتسجيل الخروج.
class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  _ProfileData? _data;
  List<CustomerAddress> _addresses = const [];
  String? _governorate;
  String? _area;
  bool _loading = true;
  bool _saving = false;
  bool _signingOut = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = AuthService.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final data = await _loadProfileData(user);
    final addresses = await AuthService.fetchAddresses();
    if (!mounted) return;
    setState(() {
      _data = data;
      _addresses = addresses;
      _loading = false;
      _nameController.text = data.name;
      _phoneController.text = data.phone;
      _emailController.text = user.email ?? '';
      if (EgyptLocations.names.contains(data.governorate)) {
        _governorate = data.governorate;
        if (EgyptLocations.areasOf(_governorate).contains(data.area)) {
          _area = data.area;
        }
      }
    });
  }

  Future<void> _reloadAddresses() async {
    final addresses = await AuthService.fetchAddresses();
    if (mounted) setState(() => _addresses = addresses);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final ar = strings.isArabic;
    String t(String arabic, String english) => ar ? arabic : english;
    final user = AuthService.currentUser;
    final data = _data;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: t('إعدادات الحساب', 'Account settings'),
              showBack: true,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: ResponsiveContent(
                maxWidth: 760,
                padding: EdgeInsets.zero,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : user == null
                    ? ListView(
                        padding: const EdgeInsets.all(AppSpacing.medium),
                        children: [
                          _ThemeModeCard(isArabic: ar),
                          const SizedBox(height: AppSpacing.medium),
                          Text(
                          t(
                            'سجل دخول الأول عشان تعدل إعدادات حسابك.',
                            'Sign in first to edit your account settings.',
                          ),
                          ),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.medium,
                          AppSpacing.xSmall,
                          AppSpacing.medium,
                          AppSpacing.large,
                        ),
                        children: [
                          _ThemeModeCard(isArabic: ar),
                          const SizedBox(height: AppSpacing.small),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.large),
                            decoration: _cardDecoration(),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Center(
                                    child: CircleAvatar(
                                      radius: 40,
                                      backgroundColor: AppColors.primary
                                          .withValues(alpha: 0.08),
                                      foregroundColor: AppColors.primary,
                                      backgroundImage:
                                          (data?.avatarUrl.isEmpty ?? true)
                                          ? null
                                          : NetworkImage(data!.avatarUrl),
                                      child: (data?.avatarUrl.isEmpty ?? true)
                                          ? const Icon(
                                              Icons.person_outline,
                                              size: 40,
                                            )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xSmall),
                                  Text(
                                    t(
                                      'الصورة الشخصية للعرض فقط، وتتغير من الموقع.',
                                      'Your photo is display-only here; change it on the website.',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: AppColors.secondaryText,
                                        ),
                                  ),
                                  const SizedBox(height: AppSpacing.medium),
                                  TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                                    controller: _nameController,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      labelText: t('الاسم', 'Name'),
                                      prefixIcon: const Icon(
                                        Icons.person_outline,
                                      ),
                                    ),
                                    validator: (value) =>
                                        (value?.trim().length ?? 0) < 3
                                        ? t(
                                            'اكتب اسمك كامل',
                                            'Enter your full name',
                                          )
                                        : null,
                                  ),
                                  const SizedBox(height: AppSpacing.small),
                                  TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      labelText: t(
                                        'رقم الموبايل',
                                        'Mobile number',
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.phone_outlined,
                                      ),
                                    ),
                                    validator: (value) =>
                                        normalizeEgyptianPhone(value ?? '') ==
                                            null
                                        ? t(
                                            'اكتب رقم موبايل مصري صحيح (11 رقم يبدأ بـ01)',
                                            'Enter a valid Egyptian mobile (11 digits starting with 01)',
                                          )
                                        : null,
                                  ),
                                  const SizedBox(height: AppSpacing.small),
                                  TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      labelText: t(
                                        'البريد الإلكتروني',
                                        'Email',
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.mail_outline,
                                      ),
                                      helperText: t(
                                        'تغيير البريد بيحتاج تأكيد من رابط هيوصل على البريد الجديد.',
                                        'Changing your email needs confirmation from a link sent to the new email.',
                                      ),
                                    ),
                                    validator: (value) =>
                                        looksLikeEmail(value ?? '')
                                        ? null
                                        : t(
                                            'اكتب إيميل صحيح',
                                            'Enter a valid email',
                                          ),
                                  ),
                                  const SizedBox(height: AppSpacing.small),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: DropdownButtonFormField<String>(
                                          key: ValueKey('gov-$_governorate'),
                                          initialValue: _governorate,
                                          isExpanded: true,
                                          decoration: InputDecoration(
                                            labelText: t(
                                              'المحافظة',
                                              'Governorate',
                                            ),
                                          ),
                                          items: [
                                            for (final name
                                                in EgyptLocations.names)
                                              DropdownMenuItem(
                                                value: name,
                                                child: Text(name),
                                              ),
                                          ],
                                          onChanged: _saving
                                              ? null
                                              : (value) => setState(() {
                                                  _governorate = value;
                                                  _area = null;
                                                }),
                                          validator: (value) => value == null
                                              ? t(
                                                  'اختار المحافظة',
                                                  'Choose governorate',
                                                )
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.small),
                                      Expanded(
                                        child: DropdownButtonFormField<String>(
                                          key: ValueKey(
                                            'area-$_governorate-$_area',
                                          ),
                                          initialValue: _area,
                                          isExpanded: true,
                                          decoration: InputDecoration(
                                            labelText: t('المنطقة', 'Area'),
                                          ),
                                          items: [
                                            for (final area
                                                in EgyptLocations.areasOf(
                                                  _governorate,
                                                ))
                                              DropdownMenuItem(
                                                value: area,
                                                child: Text(area),
                                              ),
                                          ],
                                          onChanged:
                                              _saving || _governorate == null
                                              ? null
                                              : (value) => setState(
                                                  () => _area = value,
                                                ),
                                          validator: (value) => value == null
                                              ? t(
                                                  'اختار المنطقة',
                                                  'Choose area',
                                                )
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.medium),
                                  FlowButton(
                                    label: t('حفظ', 'Save'),
                                    isLoading: _saving,
                                    onPressed: _saving ? null : _save,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          Text(
                            t('العنوان الافتراضي', 'Default address'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xSmall),
                          if (_addresses.isEmpty)
                            Text(
                              t(
                                'لسه مفيش عنوان محفوظ.',
                                'No saved address yet.',
                              ),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.secondaryText),
                            )
                          else
                            for (final address in _addresses)
                              _AddressCard(
                                address: address,
                                strings: strings,
                                onEdit: () => _editAddress(address),
                                onSetDefault: address.isDefault
                                    ? null
                                    : () => _setDefaultAddress(address),
                                onDelete: () => _deleteAddress(address),
                              ),
                          const SizedBox(height: AppSpacing.xSmall),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _addAddress(isFirst: _addresses.isEmpty),
                            icon: const Icon(Icons.add_location_alt_outlined),
                            label: Text(
                              _addresses.isEmpty
                                  ? t(
                                      'إضافة عنوان افتراضي',
                                      'Add a default address',
                                    )
                                  : t(
                                      'إضافة عنوان تاني',
                                      'Add another address',
                                    ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.large),
                          OutlinedButton.icon(
                            onPressed: _signingOut ? null : _signOut,
                            icon: _signingOut
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.logout),
                            label: Text(t('تسجيل الخروج', 'Sign out')),
                          ),
                          const SizedBox(height: AppSpacing.xSmall),
                          TextButton.icon(
                            onPressed: _deleting ? null : _confirmDeleteAccount,
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                            ),
                            icon: _deleting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.delete_outline),
                            label: Text(t('حذف حسابي', 'Delete my account')),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _ar => AppStrings.of(context).isArabic;
  String _t(String ar, String en) => _ar ? ar : en;

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await AuthService.updateProfileData(
        fullName: _nameController.text,
        phone: normalizeEgyptianPhone(_phoneController.text)!,
        governorate: _governorate!,
        area: _area!,
      );
      final newEmail = _emailController.text.trim().toLowerCase();
      final currentEmail = AuthService.currentUser?.email?.toLowerCase() ?? '';
      var emailChangeRequested = false;
      if (newEmail.isNotEmpty && newEmail != currentEmail) {
        await AuthService.updateEmail(newEmail);
        emailChangeRequested = true;
      }
      if (!mounted) return;
      _showMessage(
        context,
        emailChangeRequested
            ? _t(
                'تم حفظ بياناتك. بعتنا رابط تأكيد على بريدك الجديد، أكده عشان التغيير يتم.',
                'Saved. We sent a confirmation link to your new email; confirm it to finish the change.',
              )
            : _t('تم حفظ بياناتك', 'Your details were saved'),
      );
      await _load();
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(context, e.message(_ar));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addAddress({required bool isFirst}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AddressFormSheet(
        strings: AppStrings.of(context),
        initialName: _nameController.text.trim(),
        initialPhone: _phoneController.text.trim(),
        initialGovernorate: _governorate ?? '',
        initialArea: _area ?? '',
        defaultIsDefault: isFirst,
      ),
    );
    if (saved == true && mounted) {
      await _reloadAddresses();
      if (mounted) {
        _showMessage(context, _t('تم حفظ العنوان', 'Address saved'));
      }
    }
  }

  Future<void> _editAddress(CustomerAddress address) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AddressFormSheet(
        strings: AppStrings.of(context),
        initialName: address.fullName,
        initialPhone: address.phone,
        initialGovernorate: address.governorate,
        initialArea: address.city,
        defaultIsDefault: address.isDefault,
        existing: address,
      ),
    );
    if (saved == true && mounted) {
      await _reloadAddresses();
      if (mounted) {
        _showMessage(context, _t('تم حفظ العنوان', 'Address saved'));
      }
    }
  }

  Future<void> _setDefaultAddress(CustomerAddress address) async {
    try {
      await AuthService.setDefaultAddress(address.id);
      if (mounted) await _reloadAddresses();
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(context, e.message(_ar));
    }
  }

  Future<void> _deleteAddress(CustomerAddress address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('حذف العنوان؟', 'Delete address?')),
        content: Text(address.displayLine),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
            child: Text(_t('حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AuthService.deleteAddress(address.id);
      if (mounted) await _reloadAddresses();
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(context, e.message(_ar));
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await AuthService.signOut();
      if (mounted) context.go('/account');
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(context, e.message(_ar));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('حذف حسابك نهائيًا؟', 'Delete your account forever?')),
        content: Text(
          _t(
            'هيتم حذف حسابك وبياناتك وعناوينك المحفوظة نهائيًا ومش هتقدر ترجعهم. طلباتك السابقة هتفضل مسجلة عند المتجر من غير ربط بحسابك.',
            'Your account, details and saved addresses will be permanently deleted and cannot be recovered. Past orders stay on store record, unlinked from your account.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
            child: Text(_t('حذف حسابي', 'Delete my account')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await AuthService.deleteAccount();
      if (mounted) {
        _showMessage(context, _t('تم حذف حسابك', 'Your account was deleted'));
        context.go('/account');
      }
    } on AuthFailure catch (e) {
      if (!mounted) return;
      if (!e.requiresSupport) {
        _showMessage(context, e.message(_ar));
      } else {
        // عميل محفظة: الحذف عن طريق الدعم الفني على واتساب المتجر.
        final contactSupport = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(e.message(_ar)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(_t('إلغاء', 'Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  _t('تواصل واتساب مع الدعم الفني', 'WhatsApp support'),
                ),
              ),
            ],
          ),
        );
        if (contactSupport == true) {
          try {
            await WhatsAppService.open(
              message: _t(
                'عايز أحذف حسابي، وحسابي استخدم المحفظة',
                'I want to delete my account, and it used the wallet',
              ),
            );
          } catch (_) {
            if (!mounted) return;
            _showMessage(
              context,
              _t(
                'مش قادرين نفتح واتساب دلوقتي',
                'Could not open WhatsApp right now',
              ),
            );
          }
        }
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }
}

/// كارت عنوان محفوظ (مقفول): الاسم والتليفون وسطر العنوان، ووسم
/// «الافتراضي» لو هو الافتراضي — من غير خانات مفتوحة.
class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.strings,
    required this.onSetDefault,
    required this.onDelete,
    required this.onEdit,
  });

  final CustomerAddress address;
  final AppStrings strings;
  final VoidCallback? onSetDefault;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final ar = strings.isArabic;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xSmall),
      padding: const EdgeInsets.all(AppSpacing.small),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.04),
        borderRadius: AppRadii.cardBorderRadius,
        border: Border.all(
          color: address.isDefault
              ? AppColors.primary.withValues(alpha: 0.45)
              : AppColors.cardBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.location_on_outlined,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.xSmall),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xSmall,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      address.label.isNotEmpty
                          ? address.label
                          : address.fullName,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (address.isDefault)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: AppRadii.pillBorderRadius,
                        ),
                        child: Text(
                          ar ? 'الافتراضي' : 'Default',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                  ],
                ),
                if (address.displayLine.isNotEmpty)
                  Text(
                    address.displayLine,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.secondaryText),
                  ),
                Text(
                  '${address.fullName} • ${address.phone}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.secondaryText),
                ),
                if (onSetDefault != null)
                  TextButton(
                    onPressed: onSetDefault,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(ar ? 'اجعله الافتراضي' : 'Make default'),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: ar ? 'تغيير العنوان' : 'Edit address',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 20),
            color: AppColors.secondaryText,
          ),
          IconButton(
            tooltip: ar ? 'حذف العنوان' : 'Delete address',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 20),
            color: AppColors.secondaryText,
          ),
        ],
      ),
    );
  }
}

/// فورم عنوان جديد — بيفتح بس عند الضغط على «إضافة عنوان تاني».
class _AddressFormSheet extends StatefulWidget {
  const _AddressFormSheet({
    required this.strings,
    required this.initialName,
    required this.initialPhone,
    required this.initialGovernorate,
    required this.initialArea,
    required this.defaultIsDefault,
    this.existing,
  });

  final AppStrings strings;
  final String initialName;
  final String initialPhone;
  final String initialGovernorate;
  final String initialArea;
  final bool defaultIsDefault;

  /// العنوان اللي بيتغير (null = إضافة عنوان جديد).
  final CustomerAddress? existing;

  @override
  State<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<_AddressFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.initialName);
  late final _phoneController = TextEditingController(
    text: widget.initialPhone,
  );
  late final _streetController = TextEditingController(
    text: widget.existing?.addressLine1 ?? '',
  );
  late final _landmarkController = TextEditingController(
    text: widget.existing?.landmark ?? '',
  );
  String? _governorate;
  String? _city;
  late bool _isDefault = widget.defaultIsDefault;
  bool _busy = false;

  bool get _ar => widget.strings.isArabic;
  String _t(String ar, String en) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    if (EgyptLocations.names.contains(widget.initialGovernorate)) {
      _governorate = widget.initialGovernorate;
      if (EgyptLocations.areasOf(_governorate).contains(widget.initialArea)) {
        _city = widget.initialArea;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _streetController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.large,
          right: AppSpacing.large,
          top: AppSpacing.large,
          bottom: AppSpacing.large + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.existing == null
                      ? _t('إضافة عنوان', 'Add address')
                      : _t('تغيير العنوان', 'Edit address'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.medium),
                TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: _t('الاسم بالكامل', 'Full name'),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (value) => (value?.trim().length ?? 0) < 3
                      ? _t('اكتب الاسم كامل', 'Enter the full name')
                      : null,
                ),
                const SizedBox(height: AppSpacing.small),
                TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: _t('رقم الموبايل', 'Mobile number'),
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                  validator: (value) =>
                      normalizeEgyptianPhone(value ?? '') == null
                      ? _t(
                          'اكتب رقم موبايل مصري صحيح (11 رقم يبدأ بـ01)',
                          'Enter a valid Egyptian mobile (11 digits starting with 01)',
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.small),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('gov-$_governorate'),
                        initialValue: _governorate,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: _t('المحافظة', 'Governorate'),
                        ),
                        items: [
                          for (final name in EgyptLocations.names)
                            DropdownMenuItem(value: name, child: Text(name)),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) => setState(() {
                                _governorate = value;
                                _city = null;
                              }),
                        validator: (value) => value == null
                            ? _t('اختار المحافظة', 'Choose governorate')
                            : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.small),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('city-$_governorate-$_city'),
                        initialValue: _city,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: _t('المدينة / المنطقة', 'City / area'),
                        ),
                        items: [
                          for (final area in EgyptLocations.areasOf(
                            _governorate,
                          ))
                            DropdownMenuItem(value: area, child: Text(area)),
                        ],
                        onChanged: _busy || _governorate == null
                            ? null
                            : (value) => setState(() => _city = value),
                        validator: (value) => value == null
                            ? _t('اختار المدينة', 'Choose city')
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.small),
                TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                  controller: _streetController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: _t(
                      'العنوان بالتفصيل (شارع، عمارة، شقة)',
                      'Address details (street, building, flat)',
                    ),
                    prefixIcon: const Icon(Icons.home_outlined),
                  ),
                  validator: (value) => (value?.trim().length ?? 0) < 5
                      ? _t('اكتب العنوان بالتفصيل', 'Enter address details')
                      : null,
                ),
                const SizedBox(height: AppSpacing.small),
                TextFormField(
      // الحقل يفضل باين فوق الكيبورد مع مساحة لزرار التأكيد.
      scrollPadding: const EdgeInsets.only(bottom: 160),
                  controller: _landmarkController,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: _t(
                      'علامة مميزة (اختياري)',
                      'Landmark (optional)',
                    ),
                    prefixIcon: const Icon(Icons.place_outlined),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_t('العنوان الافتراضي', 'Default address')),
                  value: _isDefault,
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _isDefault = value),
                ),
                const SizedBox(height: AppSpacing.small),
                FlowButton(
                  label: _t('حفظ العنوان', 'Save address'),
                  isLoading: _busy,
                  onPressed: _busy ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      final address = CustomerAddress(
        id: widget.existing?.id ?? '',
        label: widget.existing?.label ?? '',
        fullName: _nameController.text.trim(),
        phone: normalizeEgyptianPhone(_phoneController.text)!,
        governorate: _governorate!,
        city: _city!,
        addressLine1: _streetController.text.trim(),
        landmark: _landmarkController.text.trim(),
        isDefault: _isDefault,
      );
      if (widget.existing == null) {
        await AuthService.addAddress(address);
      } else {
        await AuthService.updateAddress(address);
      }
      if (mounted) Navigator.pop(context, true);
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(context, e.message(_ar));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _ProfileData {
  const _ProfileData({
    required this.name,
    required this.phone,
    required this.governorate,
    required this.area,
    required this.avatarUrl,
  });

  final String name;
  final String phone;
  final String governorate;
  final String area;
  final String avatarUrl;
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
      padding: const EdgeInsets.only(bottom: AppSpacing.xSmall),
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

/// Sign In Flo blue floating particles (same as the website canvas).
class _FloParticles extends StatefulWidget {
  const _FloParticles();

  @override
  State<_FloParticles> createState() => _FloParticlesState();
}

class _FloParticlesState extends State<_FloParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final _random = math.Random(7);
  late final List<_FloParticle> _particles = List.generate(
    50,
    (_) => _FloParticle(
      x: _random.nextDouble(),
      y: _random.nextDouble(),
      size: _random.nextDouble() * 2 + 1,
      speedX: (_random.nextDouble() - 0.5) * 0.5,
      speedY: (_random.nextDouble() - 0.5) * 0.5,
      opacity: _random.nextDouble() * 0.3,
    ),
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.expand();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _FloParticlesPainter(
            particles: _particles,
            progress: _controller.value,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _FloParticle {
  const _FloParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.speedX,
    required this.speedY,
    required this.opacity,
  });

  final double x;
  final double y;
  final double size;
  final double speedX;
  final double speedY;
  final double opacity;
}

class _FloParticlesPainter extends CustomPainter {
  const _FloParticlesPainter({required this.particles, required this.progress});

  final List<_FloParticle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = progress * 20;
    for (final particle in particles) {
      var x =
          (particle.x * size.width + particle.speedX * seconds * 10) %
          size.width;
      var y =
          (particle.y * size.height + particle.speedY * seconds * 10) %
          size.height;
      if (x < 0) x += size.width;
      if (y < 0) y += size.height;
      canvas.drawCircle(
        Offset(x, y),
        particle.size,
        Paint()
          ..color = const Color(0xFF3B82F6).withValues(alpha: particle.opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_FloParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Sign In Flo social button with the blue/purple/pink hover gradient.
class _FloSocialButton extends StatefulWidget {
  const _FloSocialButton({
    required this.label,
    required this.onPressed,
    required this.child,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_FloSocialButton> createState() => _FloSocialButtonState();
}

class _FloSocialButtonState extends State<_FloSocialButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.label,
      child: Semantics(
        button: true,
        label: widget.label,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onPressed,
              onHighlightChanged: (value) => setState(() => _hovered = value),
              borderRadius: BorderRadius.circular(8),
              child: Ink(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE4E4E7)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedPositionedDirectional(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                        start: _hovered ? 0 : -400,
                        top: 0,
                        bottom: 0,
                        width: 400,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0x333B82F6),
                                Color(0x33A855F7),
                                Color(0x33EC4899),
                              ],
                            ),
                          ),
                        ),
                      ),
                      widget.child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


/// اختيار الوضع الليلي/الفاتح من إعدادات الحساب، وبيتحفظ ويسمع
/// في التطبيق كله.
class _ThemeModeCard extends ConsumerWidget {
  const _ThemeModeCard({required this.isArabic});
  final bool isArabic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(appThemeModeProvider) == ThemeMode.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Icon(dark ? Icons.dark_mode : Icons.light_mode,
              color: AppColors.primary),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isArabic ? 'مظهر التطبيق' : 'App appearance',
                    style: Theme.of(context).textTheme.titleMedium),
                Text(
                  dark
                      ? (isArabic ? 'الوضع الليلي مفعّل' : 'Dark mode is on')
                      : (isArabic ? 'الوضع الفاتح مفعّل' : 'Light mode is on'),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.secondaryText),
                ),
              ],
            ),
          ),
          SegmentedButton<bool>(
            key: const Key('theme-mode-toggle'),
            segments: [
              ButtonSegment(
                value: false,
                icon: const Icon(Icons.light_mode, size: 18),
                label: Text(isArabic ? 'فاتح' : 'Light'),
              ),
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.dark_mode, size: 18),
                label: Text(isArabic ? 'ليلي' : 'Dark'),
              ),
            ],
            selected: {dark},
            onSelectionChanged: (selection) => ref
                .read(appThemeModeProvider.notifier)
                .setDark(selection.first),
          ),
        ],
      ),
    );
  }
}
