import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/providers/app_locale_provider.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/whatsapp_service.dart';
import '../../../../design_system/tokens/app_colors.dart';
import '../../../../design_system/tokens/app_radii.dart';
import '../../../../design_system/tokens/app_spacing.dart';
import '../../../../shared/widgets/app_header.dart';
import '../../../../shared/widgets/flow_button.dart';
import '../../../../shared/widgets/responsive_content.dart';
import '../../application/auth_service.dart';
import '../../application/favorites_provider.dart';
import '../../data/egypt_locations.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final favoritesCount = ref.watch(favoritesProvider).length;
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
                          : _ProfileSection(strings: strings, user: user);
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
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

BoxDecoration _cardDecoration() => BoxDecoration(
  color: AppColors.card,
  borderRadius: AppRadii.cardBorderRadius,
  border: Border.all(color: AppColors.cardBorder),
);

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

/// بعد الدخول: الاسم والبيانات والطلبات لو موجودة + زر خروج.
class _ProfileSection extends StatefulWidget {
  const _ProfileSection({required this.strings, required this.user});

  final AppStrings strings;
  final User user;

  @override
  State<_ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends State<_ProfileSection> {
  bool _busy = false;
  late final Future<_ProfileData> _data = _load();

  bool get _ar => widget.strings.isArabic;
  String _t(String ar, String en) => _ar ? ar : en;

  Future<_ProfileData> _load() async {
    final meta = widget.user.userMetadata ?? const <String, dynamic>{};
    var name = ((meta['full_name'] ?? meta['name']) as String?)?.trim() ?? '';
    var phone = (meta['phone'] as String?)?.trim() ?? '';
    if (name.isEmpty || phone.isEmpty) {
      final profile = await AuthService.fetchProfile(widget.user.id);
      if (name.isEmpty) {
        name = (profile?['full_name'] as String?)?.trim() ?? '';
      }
      if (phone.isEmpty) phone = (profile?['phone'] as String?)?.trim() ?? '';
    }
    final orders = phone.isEmpty
        ? const <Map<String, dynamic>>[]
        : await AuthService.fetchOrdersByPhone(phone);
    return _ProfileData(name: name, phone: phone, orders: orders);
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.user.userMetadata ?? const <String, dynamic>{};
    final avatarUrl =
        (meta['avatar_url'] as String?) ?? (meta['picture'] as String?);
    final governorate = (meta['governorate'] as String?)?.trim() ?? '';
    final area = (meta['area'] as String?)?.trim() ?? '';

    return FutureBuilder<_ProfileData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final displayName = (data?.name.isNotEmpty ?? false)
            ? data!.name
            : (widget.user.email ?? widget.strings.account);
        return Container(
          padding: const EdgeInsets.all(AppSpacing.large),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          widget.user.email ?? '',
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
              if (data != null && data.phone.isNotEmpty)
                _InfoRow(
                  icon: Icons.phone_android_outlined,
                  label: _t('رقم الموبايل', 'Mobile'),
                  value: data.phone,
                ),
              if (governorate.isNotEmpty)
                _InfoRow(
                  icon: Icons.location_city_outlined,
                  label: _t('المحافظة', 'Governorate'),
                  value: governorate,
                ),
              if (area.isNotEmpty)
                _InfoRow(
                  icon: Icons.place_outlined,
                  label: _t('المنطقة', 'Area'),
                  value: area,
                ),
              const SizedBox(height: AppSpacing.small),
              Text(
                _t('طلباتي', 'My orders'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xSmall),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.small),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else if (data == null || data.orders.isEmpty)
                Text(
                  _t(
                    'لسه مفيش طلبات مربوطة بحسابك.',
                    'No orders linked to your account yet.',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.secondaryText),
                )
              else
                for (final order in data.orders)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.receipt_long_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text('${order['reference_id'] ?? ''}'),
                    subtitle: Text(
                      '${_orderStatus('${order['status'] ?? ''}')}'
                      '${order['created_at'] == null ? '' : ' • ${'${order['created_at']}'.substring(0, 10)}'}',
                    ),
                    trailing: Text(
                      '${order['total_egp'] ?? ''} ${_t('ج.م', 'EGP')}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
              const SizedBox(height: AppSpacing.medium),
              OutlinedButton.icon(
                onPressed: _busy ? null : _signOut,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout),
                label: Text(_t('تسجيل الخروج', 'Sign out')),
              ),
            ],
          ),
        );
      },
    );
  }

  String _orderStatus(String status) => switch (status) {
    'pending' => _t('قيد التأكيد', 'Pending'),
    'confirmed' => _t('تم التأكيد', 'Confirmed'),
    'shipped' => _t('تم الشحن', 'Shipped'),
    'delivered' => _t('تم التوصيل', 'Delivered'),
    'cancelled' => _t('ملغي', 'Cancelled'),
    _ => status,
  };

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await AuthService.signOut();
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
    required this.orders,
  });

  final String name;
  final String phone;
  final List<Map<String, dynamic>> orders;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xSmall),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: AppSpacing.xSmall),
          Text(
            '$label: ',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.secondaryText),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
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
