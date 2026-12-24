import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import 'account_models.dart';

/// خطأ حسابات برسالة جاهزة للعرض على العميل (عربي/إنجليزي).
class AuthFailure implements Exception {
  const AuthFailure(this.arabic, this.english, {this.requiresSupport = false});

  final String arabic;
  final String english;

  /// الحذف محتاج الدعم الفني (عميل استخدم المحفظة، migration 0016).
  final bool requiresSupport;

  String message(bool isArabic) => isArabic ? arabic : english;

  @override
  String toString() => arabic;
}

/// رفض حذف حساب عميل المحفظة ذاتيًا (migration 0016).
bool isWalletDeletionSupportError(String message) =>
    message.contains('wallet_account_deletion_requires_support');

/// تطبيع رقم موبايل مصري لصيغة 01xxxxxxxxx.
/// يقبل +20 / 0020 / 20 في الأول ومسافات وشرطات. يرجع null لو مش صالح.
String? normalizeEgyptianPhone(String input) {
  var digits = input.replaceAll(RegExp(r'[\s\-()]'), '');
  if (digits.startsWith('+20')) digits = digits.substring(3);
  if (digits.startsWith('0020')) digits = digits.substring(4);
  if (digits.startsWith('20') && digits.length == 12) {
    digits = digits.substring(2);
  }
  if (!digits.startsWith('0')) digits = '0$digits';
  if (!RegExp(r'^01[0125]\d{8}$').hasMatch(digits)) return null;
  return digits;
}

bool looksLikeEmail(String input) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(input.trim());

/// نظام حسابات One Zero Three على نفس Supabase الموقع (publishable key بس).
/// البيانات (الاسم/الرقم/المحافظة/المنطقة) بتتخزن في auth user_metadata،
/// وبيتحاول upsert في profiles (full_name, phone) — أعمدتها id, role,
/// full_name, phone بس.
abstract final class AuthService {
  static SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static GoTrueClient get _auth {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'خدمة الحسابات مش متاحة دلوقتي، حاول تاني بعد شوية.',
        'Accounts service is unavailable right now, try again later.',
      );
    }
    return client.auth;
  }

  static User? get currentUser => _client?.auth.currentUser;

  static Stream<AuthState>? get authChanges => _client?.auth.onAuthStateChange;

  /// إنشاء حساب: اسم + موبايل + إيميل + باسورد + محافظة + منطقة.
  /// يرجع true لو دخل على طول، وfalse لو محتاج تأكيد الإيميل الأول.
  static Future<bool> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required String governorate,
    required String area,
  }) async {
    try {
      final response = await _auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        emailRedirectTo: AppConfig.authRedirectUrl,
        data: {
          'full_name': fullName.trim(),
          'phone': phone,
          'governorate': governorate,
          'area': area,
        },
      );
      final user = response.user;
      if (user != null && response.session != null) {
        await _upsertProfile(
          user.id,
          fullName: fullName.trim(),
          phone: phone,
          governorate: governorate,
          area: area,
          email: email.trim().toLowerCase(),
        );
        return true;
      }
      // الإيميل مسجل قبل كده: Supabase بيرجع user من غير identities.
      if (user != null && (user.identities?.isEmpty ?? false)) {
        throw const AuthFailure(
          'الإيميل ده مسجل قبل كده، سجل دخول أو استخدم «نسيت الباسورد».',
          'This email is already registered. Sign in or use "Forgot password".',
        );
      }
      return false;
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } catch (_) {
      throw _generic;
    }
  }

  /// دخول بالإيميل أو رقم الموبايل + الباسورد.
  /// الدخول بالرقم بيعدي على RPC اسمها email_for_phone (migration 0009 من
  /// شغل الموقع) عشان يجيب الإيميل المرتبط بالرقم؛ لو لسه مش موجودة
  /// بنعرض رسالة واضحة ونوجه العميل للإيميل من غير ما حاجة تتكسر.
  static Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    final id = identifier.trim();
    var email = id.toLowerCase();
    if (!looksLikeEmail(id)) {
      final phone = normalizeEgyptianPhone(id);
      if (phone == null) {
        throw const AuthFailure(
          'اكتب إيميل صحيح أو رقم موبايل مصري صحيح (11 رقم يبدأ بـ01).',
          'Enter a valid email or Egyptian mobile number (11 digits starting with 01).',
        );
      }
      email = await _emailForPhone(phone);
    }
    try {
      await _auth.signInWithPassword(email: email, password: password);
      final user = _auth.currentUser;
      if (user != null) {
        final meta = user.userMetadata ?? const <String, dynamic>{};
        final name = (meta['full_name'] as String?)?.trim() ?? '';
        final phone = (meta['phone'] as String?)?.trim() ?? '';
        if (name.isNotEmpty || phone.isNotEmpty) {
          await _upsertProfile(
            user.id,
            fullName: name,
            phone: phone,
            governorate: (meta['governorate'] as String?)?.trim() ?? '',
            area: (meta['area'] as String?)?.trim() ?? '',
            email: user.email ?? '',
          );
        }
      }
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } catch (_) {
      throw _generic;
    }
  }

  static Future<String> _emailForPhone(String phone) async {
    final client = _client;
    if (client == null) throw _generic;
    try {
      final result = await client.rpc(
        'email_for_phone',
        params: {'p_phone': phone},
      );
      final email = (result as String?)?.trim();
      if (email == null || email.isEmpty) {
        throw const AuthFailure(
          'مفيش حساب مربوط برقم الموبايل ده. جرب الدخول بالإيميل أو اعمل حساب جديد.',
          'No account is linked to this mobile number. Try your email or create an account.',
        );
      }
      return email;
    } on AuthFailure {
      rethrow;
    } on PostgrestException catch (e) {
      // PGRST202/42883: الدالة لسه مش موجودة (migration 0009 ما اتطبقتش).
      if (e.code == 'PGRST202' || e.code == '42883') {
        throw const AuthFailure(
          'الدخول برقم الموبايل لسه مش مفعّل. سجل دخول بالإيميل بتاعك دلوقتي.',
          'Signing in with a mobile number is not enabled yet. Please sign in with your email.',
        );
      }
      throw _generic;
    } catch (_) {
      throw _generic;
    }
  }

  static Future<void> signInWithGoogle() =>
      _signInWithProvider(OAuthProvider.google, 'Google');

  static Future<void> signInWithFacebook() =>
      _signInWithProvider(OAuthProvider.facebook, 'Facebook');

  static Future<void> _signInWithProvider(
    OAuthProvider provider,
    String label,
  ) async {
    try {
      final launched = await _auth.signInWithOAuth(
        provider,
        redirectTo: AppConfig.authRedirectUrl,
      );
      if (!launched) {
        throw AuthFailure(
          'مش قادرين نفتح تسجيل الدخول بـ$label دلوقتي، حاول تاني.',
          'Could not open $label sign-in right now, try again.',
        );
      }
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('not enabled') ||
          msg.contains('unsupported provider') ||
          msg.contains('provider is not')) {
        throw AuthFailure(
          'تسجيل الدخول بـ$label لسه مش مفعّل عندنا. استخدم الإيميل أو Google دلوقتي.',
          '$label sign-in is not enabled yet. Use email or Google for now.',
        );
      }
      throw _mapAuthException(e);
    } catch (_) {
      // المتصفح الخارجي هو اللي بيكمل OAuth؛ لو المزود مش مفعّل في
      // Supabase هتظهر صفحة خطأ هناك، فبننبه العميل من هنا.
      throw AuthFailure(
        'لو ظهرت صفحة خطأ، يبقى تسجيل الدخول بـ$label لسه مش مفعّل عندنا — استخدم الإيميل أو Google.',
        'If an error page appears, $label sign-in is not enabled yet — use email or Google.',
      );
    }
  }

  /// نسيت الباسورد (خطوة 1): يبعت كود OTP على الإيميل.
  /// محتاج قالب «Reset Password» في Supabase يحتوي {{ .Token }}.
  static Future<void> sendPasswordResetCode(String email) async {
    try {
      await _auth.resetPasswordForEmail(email.trim().toLowerCase());
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } catch (_) {
      throw _generic;
    }
  }

  /// نسيت الباسورد (خطوة 2): تأكيد الكود + باسورد جديد، وبعدها العميل داخل.
  static Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _auth.verifyOTP(
        email: email.trim().toLowerCase(),
        token: code.trim(),
        type: OtpType.recovery,
      );
      await _auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('expired') || msg.contains('invalid')) {
        throw const AuthFailure(
          'الكود غلط أو انتهت صلاحيته. اطلب كود جديد وحاول تاني.',
          'The code is wrong or expired. Request a new code and try again.',
        );
      }
      throw _mapAuthException(e);
    } catch (_) {
      throw _generic;
    }
  }

  static Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      throw _generic;
    }
  }

  /// بيانات العميل من profiles لو موجودة، best-effort.
  /// avatar_url عمود migration 0012؛ لو لسه مش موجود بنرجع للأعمدة
  /// الأساسية من غير ما الشاشة تتكسر.
  static Future<Map<String, dynamic>?> fetchProfile(String userId) async {
    final client = _client;
    if (client == null) return null;
    try {
      return await client
          .from('profiles')
          .select('full_name, phone, governorate, area, avatar_url')
          .eq('id', userId)
          .maybeSingle();
    } catch (_) {
      try {
        return await client
            .from('profiles')
            .select('full_name, phone, governorate, area')
            .eq('id', userId)
            .maybeSingle();
      } catch (_) {
        return null;
      }
    }
  }

  /// طلبات العميل المسجل مربوطة بحسابه (customer_id = auth.uid()،
  /// وRLS «Customers can view own orders» بتفرض ده أصلًا)، best-effort:
  /// أي رفض بيرجع قائمة فاضية من غير ما الشاشة تتكسر.
  static Future<List<Map<String, dynamic>>> fetchMyOrders() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const [];
    try {
      final rows = await client
          .from('orders')
          .select(
            'id, reference_id, status, subtotal_egp, shipping_egp, '
            'total_egp, customer_full_name, customer_phone, '
            'address_line1, city, created_at',
          )
          .eq('customer_id', user.id)
          .order('created_at', ascending: false)
          .limit(20);
      return List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {
      return const [];
    }
  }

  /// طلب واحد برقمه المرجعي للتتبع المباشر. RLS بتخلي العميل يشوف
  /// طلباته هو بس؛ طلب ضيف أو طلب مش بتاعه بيرجع null.
  static Future<Map<String, dynamic>?> fetchOrderByReference(
    String reference,
  ) async {
    final client = _client;
    if (client == null || reference.trim().isEmpty) return null;
    try {
      return await client
          .from('orders')
          .select(
            'id, reference_id, status, subtotal_egp, shipping_egp, '
            'total_egp, customer_full_name, customer_phone, '
            'address_line1, city, created_at, confirmed_at, shipped_at, '
            'delivered_at, cancelled_at',
          )
          .eq('reference_id', reference.trim())
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  /// منتجات طلب معين (RLS: ظاهرة مع الطلب الأب لصاحبه بس).
  static Future<List<Map<String, dynamic>>> fetchOrderItems(
    String orderId,
  ) async {
    final client = _client;
    if (client == null || orderId.isEmpty) return const [];
    try {
      final rows = await client
          .from('order_items')
          .select('product_name_ar, product_name_en, unit_price_egp, quantity')
          .eq('order_id', orderId);
      return List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {
      return const [];
    }
  }

  /// عناوين العميل المحفوظة، الافتراضي الأول. best-effort.
  static Future<List<CustomerAddress>> fetchAddresses() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const [];
    try {
      final rows = await client
          .from('customer_addresses')
          .select(
            'id, label, full_name, phone, governorate_code, city, '
            'address_line1, landmark, is_default, created_at',
          )
          .eq('customer_id', user.id)
          .order('is_default', ascending: false)
          .order('created_at', ascending: true);
      return [
        for (final row in rows as List)
          CustomerAddress.fromRow(Map<String, dynamic>.from(row as Map)),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// إضافة عنوان جديد. لو افتراضي، بنلغي افتراضية الباقي الأول
  /// (نفس منطق الموقع في actions.ts).
  static Future<void> addAddress(CustomerAddress address) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) throw _generic;
    try {
      if (address.isDefault) {
        await client
            .from('customer_addresses')
            .update({'is_default': false})
            .eq('customer_id', user.id);
      }
      await client
          .from('customer_addresses')
          .insert(address.toInsertRow(user.id));
    } on PostgrestException {
      throw const AuthFailure(
        'مش قادرين نحفظ العنوان دلوقتي، حاول تاني بعد شوية.',
        'Could not save the address right now, try again later.',
      );
    } catch (_) {
      throw _generic;
    }
  }

  static Future<void> setDefaultAddress(String addressId) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) throw _generic;
    try {
      await client
          .from('customer_addresses')
          .update({'is_default': false})
          .eq('customer_id', user.id);
      await client
          .from('customer_addresses')
          .update({'is_default': true})
          .eq('id', addressId)
          .eq('customer_id', user.id);
    } catch (_) {
      throw _generic;
    }
  }

  static Future<void> deleteAddress(String addressId) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) throw _generic;
    try {
      await client
          .from('customer_addresses')
          .delete()
          .eq('id', addressId)
          .eq('customer_id', user.id);
    } catch (_) {
      throw _generic;
    }
  }

  /// تعديل بيانات العميل: user_metadata + profiles (نفس أماكن الحفظ
  /// وقت إنشاء الحساب). الإيميل مش بيتعدل من هنا.
  static Future<void> updateProfileData({
    required String fullName,
    required String phone,
    required String governorate,
    required String area,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw _generic;
    try {
      await _auth.updateUser(
        UserAttributes(
          data: {
            'full_name': fullName.trim(),
            'phone': phone,
            'governorate': governorate,
            'area': area,
          },
        ),
      );
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } catch (_) {
      throw _generic;
    }
    await _upsertProfile(
      user.id,
      fullName: fullName.trim(),
      phone: phone,
      governorate: governorate,
      area: area,
      email: user.email ?? '',
    );
  }

  /// تغيير البريد: Supabase بيبعت رابط تأكيد على البريد الجديد،
  /// والتغيير ما بيتمش غير بعد التأكيد منه (وكمان رابط للبريد
  /// القديم لو Secure email change مفعّلة). profiles.email ما
  /// بيتحدثش هنا عشان الدخول برقم الموبايل ما يروحش لبريد لسه
  /// ما اتأكدش؛ بيتحدث مع أول دخول بعد التأكيد (_upsertProfile).
  static Future<void> updateEmail(String newEmail) async {
    if (_auth.currentUser == null) throw _generic;
    try {
      await _auth.updateUser(
        UserAttributes(email: newEmail.trim().toLowerCase()),
      );
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('already') || msg.contains('exists')) {
        throw const AuthFailure(
          'البريد ده مستخدم في حساب تاني.',
          'This email is already used by another account.',
        );
      }
      throw _mapAuthException(e);
    } catch (_) {
      throw _generic;
    }
  }

  /// تغيير عنوان محفوظ. لو بقى افتراضي، بنلغي افتراضية الباقي الأول
  /// (نفس منطق الإضافة والموقع).
  static Future<void> updateAddress(CustomerAddress address) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || address.id.isEmpty) throw _generic;
    try {
      if (address.isDefault) {
        await client
            .from('customer_addresses')
            .update({'is_default': false})
            .eq('customer_id', user.id)
            .neq('id', address.id);
      }
      await client
          .from('customer_addresses')
          .update(address.toInsertRow(user.id)..remove('customer_id'))
          .eq('id', address.id)
          .eq('customer_id', user.id);
    } on PostgrestException {
      throw const AuthFailure(
        'مش قادرين نحفظ العنوان دلوقتي، حاول تاني بعد شوية.',
        'Could not save the address right now, try again later.',
      );
    } catch (_) {
      throw _generic;
    }
  }

  /// حذف الحساب نهائيًا عن طريق RPC اسمها delete_my_account
  /// (migration 0012). لو لسه مش مطبقة على الرئيسي بنعرض خطأ واضح
  /// إن الحذف مش مفعّل — مش نجاح كاذب. بعد الحذف بنعمل خروج محلي.
  static Future<void> deleteAccount() async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) throw _generic;
    try {
      await client.rpc('delete_my_account');
    } on PostgrestException catch (e) {
      // قرار أحمد: عميل المحفظة يحذف عن طريق الدعم الفني (0016).
      if (isWalletDeletionSupportError(e.message)) {
        throw const AuthFailure(
          'حسابك استخدم المحفظة، تواصل مع الدعم الفني لحذف الحساب',
          'Your account used the wallet, contact support to delete it',
          requiresSupport: true,
        );
      }
      // PGRST202/42883: الدالة لسه مش موجودة (0012 ما اتطبقتش).
      if (e.code == 'PGRST202' || e.code == '42883') {
        throw const AuthFailure(
          'حذف الحساب لسه مش مفعّل عندنا، حسابك ما اتحذفش. '
              'تواصل معانا على واتساب وهنحذفهولك.',
          'Account deletion is not enabled yet, your account was not '
              'deleted. Contact us on WhatsApp and we will delete it.',
        );
      }
      throw const AuthFailure(
        'مش قادرين نحذف الحساب دلوقتي، حسابك ما اتحذفش. حاول تاني بعد شوية.',
        'Could not delete your account right now, it was not deleted. '
            'Try again later.',
      );
    } catch (_) {
      throw _generic;
    }
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // الحساب اتحذف فعلًا؛ الجلسة المحلية هتنتهي مع أول طلب.
    }
  }

  /// طلب مرتجع لطلب اتسلم فعلًا، عن طريق RPC اسمها
  /// request_order_return (migration 0012): بتغير حالة الطلب في
  /// قاعدة البيانات لـ return_requested لو الطلب بتاع العميل
  /// واتسلم ولسه جوه مهلة الـ14 يوم. لو الـmigration لسه مش مطبقة
  /// أو الطلب مش مؤهل، خطأ واضح — مش نجاح كاذب.
  static Future<void> requestReturn(String reference) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) throw _generic;
    try {
      await client.rpc(
        'request_order_return',
        params: {'p_reference': reference},
      );
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.code == '42883') {
        throw const AuthFailure(
          'طلب المرتجع من التطبيق لسه مش مفعّل عندنا. تواصل معانا على واتساب وهنرتب المرتجع.',
          'Returns from the app are not enabled yet. Contact us on WhatsApp and we will arrange the return.',
        );
      }
      final msg = e.message.toLowerCase();
      if (msg.contains('return window expired')) {
        throw const AuthFailure(
          'مهلة المرتجع (14 يوم من الاستلام) خلصت للطلب ده.',
          'The 14-day return window for this order has ended.',
        );
      }
      if (msg.contains('not delivered')) {
        throw const AuthFailure(
          'المرتجع متاح بعد ما الطلب يوصلك ويتسجل إنه اتسلم.',
          'Returns are available after the order is delivered.',
        );
      }
      if (msg.contains('order not found')) {
        throw const AuthFailure(
          'مش لاقيين الطلب ده مربوط بحسابك.',
          'This order is not linked to your account.',
        );
      }
      throw const AuthFailure(
        'مش قادرين نسجل طلب المرتجع دلوقتي، حاول تاني بعد شوية.',
        'Could not register the return request right now, try again later.',
      );
    } catch (_) {
      throw _generic;
    }
  }

  static Future<void> _upsertProfile(
    String userId, {
    String fullName = '',
    String phone = '',
    String governorate = '',
    String area = '',
    String email = '',
  }) async {
    final client = _client;
    if (client == null) return;
    final full = <String, dynamic>{
      'id': userId,
      if (fullName.isNotEmpty) 'full_name': fullName,
      if (phone.isNotEmpty) 'phone': phone,
      if (governorate.isNotEmpty) 'governorate': governorate,
      if (area.isNotEmpty) 'area': area,
      if (email.isNotEmpty) 'email': email,
    };
    try {
      // أعمدة كاملة بعد migration 0009.
      await client.from('profiles').upsert(full);
    } catch (_) {
      try {
        // قبل 0009: الأعمدة الأساسية بس (id, role, full_name, phone).
        await client.from('profiles').upsert({
          'id': userId,
          if (fullName.isNotEmpty) 'full_name': fullName,
          if (phone.isNotEmpty) 'phone': phone,
        });
      } catch (_) {
        // best-effort: البيانات الأساسية محفوظة في user_metadata أصلًا.
      }
    }
  }

  static const _generic = AuthFailure(
    'حصلت مشكلة، حاول تاني بعد شوية.',
    'Something went wrong, try again later.',
  );

  static AuthFailure _mapAuthException(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return const AuthFailure(
        'الإيميل/الرقم أو الباسورد غلط. راجعهم وحاول تاني.',
        'Wrong email/number or password. Check them and try again.',
      );
    }
    if (msg.contains('email not confirmed')) {
      return const AuthFailure(
        'لازم تأكد إيميلك الأول من الرسالة اللي وصلتك، وبعدين سجل دخول.',
        'Confirm your email from the message we sent, then sign in.',
      );
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return const AuthFailure(
        'الإيميل ده مسجل قبل كده، سجل دخول أو استخدم «نسيت الباسورد».',
        'This email is already registered. Sign in or use "Forgot password".',
      );
    }
    if (msg.contains('password') &&
        (msg.contains('least') ||
            msg.contains('weak') ||
            msg.contains('short'))) {
      return const AuthFailure(
        'الباسورد قصير، خليه 6 حروف/أرقام على الأقل.',
        'Password is too short, use at least 6 characters.',
      );
    }
    if (msg.contains('rate limit') || msg.contains('too many')) {
      return const AuthFailure(
        'محاولات كتير في وقت قصير، استنى دقيقة وحاول تاني.',
        'Too many attempts, wait a minute and try again.',
      );
    }
    if (msg.contains('invalid email') || msg.contains('unable to validate')) {
      return const AuthFailure('اكتب إيميل صحيح.', 'Enter a valid email.');
    }
    return _generic;
  }
}
