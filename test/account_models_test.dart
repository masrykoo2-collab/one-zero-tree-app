import 'package:flutter_test/flutter_test.dart';
import 'package:one_zero_three_app/features/account/application/account_models.dart';

void main() {
  group('CustomerAddress', () {
    test('parses a customer_addresses row and builds the display line', () {
      final address = CustomerAddress.fromRow({
        'id': 'a1',
        'full_name': 'عميل تجريبي',
        'phone': '01000000001',
        'governorate_code': 'القاهرة',
        'city': 'مدينة نصر',
        'address_line1': 'شارع مصطفى النحاس، عمارة 5',
        'landmark': 'جنب سيتي ستارز',
        'is_default': true,
      });
      expect(address.isDefault, isTrue);
      expect(
        address.displayLine,
        'القاهرة - مدينة نصر - شارع مصطفى النحاس، عمارة 5 - جنب سيتي ستارز',
      );
    });

    test('display line skips empty parts', () {
      const address = CustomerAddress(
        id: 'a2',
        fullName: 'عميل',
        phone: '01000000001',
        addressLine1: 'شارع الجمهورية',
      );
      expect(address.displayLine, 'شارع الجمهورية');
    });

    test('insert row carries customer id and default flag', () {
      const address = CustomerAddress(
        id: '',
        fullName: 'عميل',
        phone: '01000000001',
        governorate: 'الجيزة',
        city: '6 أكتوبر',
        addressLine1: 'الحي الأول',
        isDefault: true,
      );
      final row = address.toInsertRow('user-1');
      expect(row['customer_id'], 'user-1');
      expect(row['governorate_code'], 'الجيزة');
      expect(row['city'], '6 أكتوبر');
      expect(row['is_default'], isTrue);
    });
  });

  group('order tracking stages', () {
    test('maps each status to completed stages', () {
      expect(completedStagesForStatus('pending'), 1);
      expect(completedStagesForStatus('confirmed'), 2);
      expect(completedStagesForStatus('preparing'), 3);
      expect(completedStagesForStatus('shipped'), 4);
      expect(completedStagesForStatus('out_for_delivery'), 5);
      expect(completedStagesForStatus('delivered'), 6);
    });

    test('return statuses keep the full timeline', () {
      expect(completedStagesForStatus('return_requested'), 6);
      expect(completedStagesForStatus('returned'), 6);
    });

    test('cancelled and unknown statuses complete no stages', () {
      expect(completedStagesForStatus('cancelled'), 0);
      expect(completedStagesForStatus('whatever'), 0);
      expect(isCancelledStatus('cancelled'), isTrue);
      expect(isCancelledStatus('pending'), isFalse);
    });
  });
}
