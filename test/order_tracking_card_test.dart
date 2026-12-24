import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_zero_three_app/design_system/theme/app_theme.dart';
import 'package:one_zero_three_app/features/orders/data/order_tracking_repository.dart';
import 'package:one_zero_three_app/features/orders/presentation/widgets/order_tracking_card.dart';

Widget _app(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: AppTheme.lightTheme(languageCode: locale.languageCode),
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

OrderTrackingCard _card({
  String status = 'shipped',
  String? courierPhone,
  VoidCallback? onCopyReference,
  VoidCallback? onCourierWhatsApp,
  VoidCallback? onCourierCall,
}) {
  return OrderTrackingCard(
    reference: 'OZT-TEST-001',
    status: status,
    createdAt: DateTime(2026, 12, 24, 10, 30),
    items: const [
      OrderTrackingItemData(
        name: 'سماعة بلوتوث تجريبية',
        quantity: 1,
        unitPriceEgp: 450,
      ),
      OrderTrackingItemData(
        name: 'جراب موبايل تجريبي',
        quantity: 2,
        unitPriceEgp: 120,
      ),
    ],
    subtotalEgp: 690,
    shippingEgp: 75,
    totalEgp: 765,
    courierPhone: courierPhone,
    onCopyReference: onCopyReference,
    onCourierWhatsApp: onCourierWhatsApp,
    onCourierCall: onCourierCall,
  );
}

void main() {
  group('trackingStepIndexForStatus', () {
    test('maps live statuses to the five design steps', () {
      expect(trackingStepIndexForStatus('pending'), -1);
      expect(trackingStepIndexForStatus('confirmed'), 0);
      expect(trackingStepIndexForStatus('preparing'), 1);
      expect(trackingStepIndexForStatus('shipped'), 2);
      expect(trackingStepIndexForStatus('out_for_delivery'), 3);
      expect(trackingStepIndexForStatus('delivered'), 4);
    });

    test('cancelled and return statuses have no progress', () {
      for (final status in ['cancelled', 'returned', 'return_requested']) {
        expect(trackingStepIndexForStatus(status), isNull, reason: status);
        expect(isNoProgressOrderStatus(status), isTrue, reason: status);
      }
      expect(trackingStepIndexForStatus('whatever'), isNull);
    });

    test('step labels are exactly the design labels', () {
      expect(orderTrackingStepLabelsAr, [
        'تم التأكيد',
        'التحضير',
        'في شركة الشحن',
        'في الطريق إليك',
        'تم التوصيل ليك',
      ]);
      expect(trackingStatusLabel('pending', isArabic: true), 'قيد التأكيد');
      expect(trackingStatusLabel('shipped', isArabic: true), 'في شركة الشحن');
      expect(
        trackingStatusLabel('delivered', isArabic: true),
        'تم التوصيل ليك',
      );
    });
  });

  group('mergeOrderItemImages', () {
    test('prefers the primary product image, else first by sort order', () {
      final merged = mergeOrderItemImages(
        [
          {'product_id': 'p1', 'product_name_ar': 'أ'},
          {'product_id': 'p2', 'product_name_ar': 'ب'},
          {'product_id': 'p3', 'product_name_ar': 'ج'},
        ],
        [
          {
            'product_id': 'p1',
            'url': '/a.jpg',
            'is_primary': false,
            'sort_order': 1,
          },
          {
            'product_id': 'p1',
            'url': '/b.jpg',
            'is_primary': true,
            'sort_order': 2,
          },
          {
            'product_id': 'p2',
            'url': '/c.jpg',
            'is_primary': false,
            'sort_order': 5,
          },
          {
            'product_id': 'p2',
            'url': '/d.jpg',
            'is_primary': false,
            'sort_order': 3,
          },
        ],
      );
      expect(merged[0]['image_url'], endsWith('/b.jpg'));
      expect(merged[1]['image_url'], endsWith('/d.jpg'));
      expect(merged[2].containsKey('image_url'), isFalse);
    });
  });

  group('OrderTrackingCard', () {
    testWidgets('shipped order shows design, real data, disabled courier', (
      tester,
    ) async {
      var copied = false;
      await tester.pumpWidget(
        _app(_card(onCopyReference: () => copied = true)),
      );
      await tester.pumpAndSettle();

      // الهيدر والشارة والمنتجات والإجمالي.
      expect(find.textContaining('OZT-TEST-001'), findsOneWidget);
      expect(
        find.byKey(const Key('order-tracking-status-badge')),
        findsOneWidget,
      );
      expect(find.text('في شركة الشحن'), findsWidgets);
      expect(find.text('2 منتجات'), findsOneWidget);
      expect(find.text('3 قطع'), findsOneWidget);
      expect(find.text('سماعة بلوتوث تجريبية'), findsOneWidget);
      expect(find.text('جراب موبايل تجريبي'), findsOneWidget);
      expect(find.text('× 2'), findsOneWidget);
      expect(find.textContaining('765'), findsWidgets);

      // الخطوات الخمسة بالظبط، والتقدم واصل لخطوة شركة الشحن (2 من 4).
      for (final label in orderTrackingStepLabelsAr) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      final fill = tester.widget<FractionallySizedBox>(
        find.byKey(const Key('order-tracking-progress-fill')),
      );
      expect(fill.heightFactor, closeTo(0.5, 0.01));

      // المندوب: النص المطلوب والأزرار معطلة، من غير رقم مخترع.
      expect(
        find.text('رقم المندوب هيظهر لما الطلب يبقى في الطريق إليك'),
        findsOneWidget,
      );
      final whatsapp = tester.widget<InkWell>(
        find.byKey(const Key('order-tracking-courier-whatsapp')),
      );
      final call = tester.widget<InkWell>(
        find.byKey(const Key('order-tracking-courier-call')),
      );
      expect(whatsapp.onTap, isNull);
      expect(call.onTap, isNull);

      // مفيش أي جزء ديمو.
      expect(find.textContaining('Simulate'), findsNothing);
      expect(find.textContaining('Replay'), findsNothing);

      await tester.tap(find.byKey(const Key('order-tracking-copy')));
      expect(copied, isTrue);
    });

    testWidgets('pending is before confirmation with zero progress', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_card(status: 'pending')));
      await tester.pumpAndSettle();
      expect(find.text('قيد التأكيد'), findsOneWidget);
      expect(find.text('الطلب وصل ومستني تأكيد المتجر'), findsOneWidget);
      final fill = tester.widget<FractionallySizedBox>(
        find.byKey(const Key('order-tracking-progress-fill')),
      );
      expect(fill.heightFactor, 0);
    });

    testWidgets('cancelled and return statuses are badge without progress', (
      tester,
    ) async {
      for (final (status, badge) in [
        ('cancelled', 'ملغي'),
        ('return_requested', 'تم طلب المرتجع'),
        ('returned', 'تم المرتجع'),
      ]) {
        await tester.pumpWidget(_app(_card(status: status)));
        await tester.pumpAndSettle();
        expect(find.text(badge), findsWidgets, reason: status);
        expect(
          find.byKey(const Key('order-tracking-no-progress')),
          findsOneWidget,
          reason: status,
        );
        expect(
          find.byKey(const Key('order-tracking-timeline')),
          findsNothing,
          reason: status,
        );
      }
    });

    testWidgets('courier buttons activate only out for delivery with phone', (
      tester,
    ) async {
      var whatsappTaps = 0;
      var callTaps = 0;
      await tester.pumpWidget(
        _app(
          _card(
            status: 'out_for_delivery',
            courierPhone: '01000000000',
            onCourierWhatsApp: () => whatsappTaps++,
            onCourierCall: () => callTaps++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('01000000000'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('order-tracking-courier-whatsapp')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('order-tracking-courier-whatsapp')),
      );
      await tester.tap(find.byKey(const Key('order-tracking-courier-call')));
      expect(whatsappTaps, 1);
      expect(callTaps, 1);

      // نفس الحالة من غير رقم: لسه معطلة وبالنص المطلوب.
      await tester.pumpWidget(_app(_card(status: 'out_for_delivery')));
      await tester.pumpAndSettle();
      expect(
        find.text('رقم المندوب هيظهر لما الطلب يبقى في الطريق إليك'),
        findsOneWidget,
      );
      final whatsapp = tester.widget<InkWell>(
        find.byKey(const Key('order-tracking-courier-whatsapp')),
      );
      expect(whatsapp.onTap, isNull);
    });

    testWidgets('delivered completes all steps', (tester) async {
      await tester.pumpWidget(_app(_card(status: 'delivered')));
      await tester.pumpAndSettle();
      expect(find.text('تم التوصيل ليك'), findsWidgets);
      final fill = tester.widget<FractionallySizedBox>(
        find.byKey(const Key('order-tracking-progress-fill')),
      );
      expect(fill.heightFactor, closeTo(1, 0.01));
      expect(find.text('الطلب اتسلم خلاص'), findsOneWidget);
    });
  });
}
