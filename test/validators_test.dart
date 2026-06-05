import 'package:flutter_test/flutter_test.dart';
import 'package:nfc_token_app/core/utils/validators.dart';

void main() {
  group('Validators.tokenValue', () {
    test('rejects empty', () => expect(Validators.tokenValue(''), isNotNull));
    test('rejects non-numeric',
        () => expect(Validators.tokenValue('abc'), isNotNull));
    test('rejects zero / negative', () {
      expect(Validators.tokenValue('0'), isNotNull);
      expect(Validators.tokenValue('-5'), isNotNull);
    });
    test('rejects > 2 decimals',
        () => expect(Validators.tokenValue('1.234'), isNotNull));
    test('accepts valid value',
        () => expect(Validators.tokenValue('12.50'), isNull));
  });

  group('Validators.metadata', () {
    test('accepts null/empty', () {
      expect(Validators.metadata(null), isNull);
      expect(Validators.metadata(''), isNull);
    });
    test('rejects > 200 chars',
        () => expect(Validators.metadata('a' * 201), isNotNull));
  });

  group('Validators.displayName', () {
    test('rejects empty', () => expect(Validators.displayName(' '), isNotNull));
    test('rejects too short',
        () => expect(Validators.displayName('a'), isNotNull));
    test('accepts valid',
        () => expect(Validators.displayName('Diallo'), isNull));
  });

  group('Validators.pin', () {
    test('rejects wrong length',
        () => expect(Validators.pin('123'), isNotNull));
    test('rejects non-digits',
        () => expect(Validators.pin('12a456'), isNotNull));
    test('accepts 6 digits', () => expect(Validators.pin('123456'), isNull));
  });

  group('Validators.expiryDate', () {
    test('accepts null', () => expect(Validators.expiryDate(null), isNull));
    test('rejects past date',
        () => expect(Validators.expiryDate(DateTime(2000)), isNotNull));
    test('accepts future date', () {
      expect(
          Validators.expiryDate(
              DateTime.now().add(const Duration(days: 1))),
          isNull);
    });
  });
}
