import 'package:flutter_test/flutter_test.dart';
import 'package:one_zero_three_app/features/account/application/auth_service.dart';
import 'package:one_zero_three_app/features/account/data/egypt_locations.dart';

void main() {
  group('normalizeEgyptianPhone', () {
    test('accepts plain 01 number', () {
      expect(normalizeEgyptianPhone('01094885643'), '01094885643');
    });

    test('strips +20 / 0020 / spaces and dashes', () {
      expect(normalizeEgyptianPhone('+20 109 488 5643'), '01094885643');
      expect(normalizeEgyptianPhone('00201094885643'), '01094885643');
      expect(normalizeEgyptianPhone('010-9488-5643'), '01094885643');
    });

    test('rejects invalid numbers', () {
      expect(normalizeEgyptianPhone('01394885643'), isNull);
      expect(normalizeEgyptianPhone('0109488564'), isNull);
      expect(normalizeEgyptianPhone('hello'), isNull);
      expect(normalizeEgyptianPhone(''), isNull);
    });
  });

  group('wallet account deletion', () {
    test('recognizes the support-required refusal', () {
      expect(
        isWalletDeletionSupportError(
          'wallet_account_deletion_requires_support',
        ),
        isTrue,
      );
      expect(isWalletDeletionSupportError('not authenticated'), isFalse);
    });
  });

  group('looksLikeEmail', () {
    test('valid and invalid emails', () {
      expect(looksLikeEmail('a@b.com'), isTrue);
      expect(looksLikeEmail('01094885643'), isFalse);
      expect(looksLikeEmail('a@b'), isFalse);
    });
  });

  group('EgyptLocations', () {
    test('has all 27 governorates, each with areas', () {
      expect(EgyptLocations.names.length, 27);
      expect(EgyptLocations.names.toSet().length, 27);
      for (final name in EgyptLocations.names) {
        expect(EgyptLocations.areasOf(name), isNotEmpty, reason: name);
      }
    });

    test('areas change with governorate', () {
      expect(EgyptLocations.areasOf('القاهرة'), contains('مدينة نصر'));
      expect(EgyptLocations.areasOf('الجيزة'), contains('6 أكتوبر'));
      expect(EgyptLocations.areasOf(null), isEmpty);
    });
  });
}
