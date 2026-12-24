import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/shared/widgets/double_back_exit.dart';

void main() {
  testWidgets('back goes one step back to the previous page', (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/page'),
              child: const Text('افتح'),
            ),
          ),
        ),
        GoRoute(
          path: '/page',
          builder: (context, state) => DoubleBackExit(
            child: Scaffold(
              body: TextButton(
                onPressed: () => context.push('/page2'),
                child: const Text('التالي'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/page2',
          builder: (context, state) =>
              const DoubleBackExit(child: Scaffold(body: Text('صفحة تانية'))),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('صفحة تانية'), findsOneWidget);

    // One back press: one step back to the previous page, not home.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('صفحة تانية'), findsNothing);
    expect(find.text('التالي'), findsOneWidget);
    expect(find.text('دوس تاني للخروج'), findsNothing);

    // Another back press: one more step back, to home.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('افتح'), findsOneWidget);
  });
}
