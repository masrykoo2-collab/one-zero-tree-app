import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// شاشة رجوع Google/Facebook: تبدّل كود الـdeep link بجلسة
/// (لو Supabase ما كمّلهاش لوحده) وبعدين تروح لصفحة الحساب.
class AuthCallbackScreen extends StatefulWidget {
  const AuthCallbackScreen({super.key, required this.code, this.exchange});

  final String? code;

  /// للاختبار بس؛ في الحقيقي بيستخدم Supabase.
  final Future<void> Function(String code)? exchange;

  @override
  State<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends State<AuthCallbackScreen> {
  @override
  void initState() {
    super.initState();
    _complete();
  }

  Future<void> _complete() async {
    final code = widget.code;
    try {
      if (code != null && code.isNotEmpty) {
        if (widget.exchange != null) {
          await widget.exchange!(code);
        } else if (Supabase.instance.client.auth.currentSession == null) {
          await Supabase.instance.client.auth.exchangeCodeForSession(code);
        }
      }
    } catch (_) {
      // الكود ممكن يكون اتبدّل خلاص بواسطة Supabase نفسه؛
      // صفحة الحساب هتعرض الحالة الحقيقية للجلسة.
    }
    if (mounted) context.go('/account');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('جارٍ إكمال تسجيل الدخول…'),
          ],
        ),
      ),
    );
  }
}
