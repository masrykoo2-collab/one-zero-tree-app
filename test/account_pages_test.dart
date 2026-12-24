import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/core/localization/app_strings.dart';
import 'package:one_zero_three_app/features/account/presentation/pages/account_screen.dart';

Widget _wrap(Widget child, {bool scroll = true}) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: scroll ? SingleChildScrollView(child: child) : child,
      ),
    ),
  );
}

/// ترتيب صفحات الحساب (طلب أحمد 2026-12-24): قبل الدخول صفحة
/// الدخول بس، وبعد الدخول الصورة والاسم والرقم وأزرار الصفحات.
void main() {
  testWidgets('guest sees only sign-in, nothing about orders below', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // من غير Supabase مهيأ: AuthService بيرجع null = ضيف.
    await tester.pumpWidget(_wrap(const AccountScreen(), scroll: false));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('أهلًا بعودتك'), findsOneWidget);
    expect(find.text('طلباتي'), findsNothing);
    expect(find.text('المفضلة'), findsNothing);
    expect(find.text('المحفظة'), findsNothing);
    expect(find.text('إعدادات الحساب'), findsNothing);
    expect(find.textContaining('عنوان'), findsNothing);
  });

  testWidgets('account home: photo, name, phone, four page buttons only', (
    tester,
  ) async {
    var orders = 0, favorites = 0, wallet = 0, settings = 0;
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => AccountHomeView(
            strings: AppStrings.of(context),
            name: 'أحمد مصري',
            phone: '01094885643',
            avatarUrl: '',
            favoritesCount: 2,
            onOrders: () => orders++,
            onFavorites: () => favorites++,
            onWallet: () => wallet++,
            onSettings: () => settings++,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(find.text('أحمد مصري'), findsOneWidget);
    expect(find.text('01094885643'), findsOneWidget);
    // الاسم والرقم تحت الصورة.
    final avatarBottom = tester.getBottomLeft(find.byType(CircleAvatar)).dy;
    expect(
      tester.getTopLeft(find.text('أحمد مصري')).dy,
      greaterThan(avatarBottom),
    );
    expect(
      tester.getTopLeft(find.text('01094885643')).dy,
      greaterThan(tester.getTopLeft(find.text('أحمد مصري')).dy),
    );

    expect(find.text('طلباتي'), findsOneWidget);
    expect(find.text('المفضلة'), findsOneWidget);
    expect(find.text('المحفظة'), findsOneWidget);
    expect(find.text('إعدادات الحساب'), findsOneWidget);
    // لا عناوين ولا حذف ولا خروج ولا رصيد في صفحة الحساب.
    expect(find.textContaining('عنوان'), findsNothing);
    expect(find.textContaining('حذف'), findsNothing);
    expect(find.textContaining('تسجيل الخروج'), findsNothing);
    expect(find.textContaining('رصيد'), findsNothing);

    await tester.tap(find.text('طلباتي'));
    await tester.tap(find.text('المفضلة'));
    await tester.tap(find.text('المحفظة'));
    await tester.tap(find.text('إعدادات الحساب'));
    expect([orders, favorites, wallet, settings], [1, 1, 1, 1]);
  });
}
