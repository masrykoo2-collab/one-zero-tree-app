import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/shared/widgets/double_back_exit.dart';

void main() {
  testWidgets('any page needs two back presses to leave', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DoubleBackExit(
                    child: Scaffold(body: Text('صفحة مفتوحة')),
                  ),
                ),
              ),
              child: const Text('افتح'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('صفحة مفتوحة'), findsOneWidget);

    // First back press: stays on the page and asks for a second press.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('صفحة مفتوحة'), findsOneWidget);
    expect(find.text('دوس تاني للخروج'), findsOneWidget);

    // Second back press within the window: leaves the page.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('صفحة مفتوحة'), findsNothing);
    expect(find.text('افتح'), findsOneWidget);
  });
}
