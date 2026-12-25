/// رجوع تسجيل الدخول (Google/Facebook) من المتصفح:
/// `com.onezerothree.app://login-callback/?code=...`
bool isAuthCallback(Uri uri) =>
    (uri.scheme == 'com.onezerothree.app' && uri.host == 'login-callback') ||
    uri.path == '/login-callback';

String? authCallbackRedirect(Uri uri) {
  if (!isAuthCallback(uri) || uri.path == '/login-callback') return null;
  final code = uri.queryParameters['code'];
  return code == null
      ? '/login-callback'
      : '/login-callback?code=${Uri.encodeQueryComponent(code)}';
}
