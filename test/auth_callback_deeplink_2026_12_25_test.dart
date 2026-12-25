import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/app/router/auth_callback.dart';
import 'package:one_zero_three_app/features/account/presentation/pages/auth_callback_screen.dart';

void main() {
  test('real deep link maps to callback route keeping code', () {
    expect(
      authCallbackRedirect(
        Uri.parse('com.onezerothree.app://login-callback/?code=abc-123'),
      ),
      '/login-callback?code=abc-123',
    );
    expect(authCallbackRedirect(Uri.parse('/login-callback?code=x')), isNull);
    expect(authCallbackRedirect(Uri.parse('/home')), isNull);
  });

  testWidgets('unmatched deep link via onException lands on account',
      (tester) async {
    String? exchanged;
    final router = GoRouter(
      initialLocation: '/home',
      redirect: (context, state) => authCallbackRedirect(state.uri),
      onException: (context, state, router) {
        router.go(authCallbackRedirect(state.uri) ?? '/home');
      },
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/login-callback',
          builder: (_, state) => AuthCallbackScreen(
            code: state.uri.queryParameters['code'],
            exchange: (code) async => exchanged = code,
          ),
        ),
        GoRoute(
          path: '/account',
          builder: (_, _) => const Scaffold(body: Text('حسابي')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    // نفس شكل الرجوع الحقيقي من Google على موبايل أحمد.
    router.go('com.onezerothree.app://login-callback/?code=fake-code');
    await tester.pumpAndSettle();
    expect(find.textContaining('Page Not Found'), findsNothing);
    expect(exchanged, 'fake-code');
    expect(find.text('حسابي'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../your_files/one-zero-three-app-screenshots/google-callback-success-2026-12-25.png',
      ),
    );
  });
}
