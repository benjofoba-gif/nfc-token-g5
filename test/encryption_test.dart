import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nfc_token_app/core/services/encryption_service.dart';
import 'package:nfc_token_app/models/token_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('encrypt/decrypt round-trips a token payload', () async {
    final service = EncryptionService();
    await service.init();

    final token = Token(
      id: 'tok-1',
      type: TokenType.voucher,
      value: 25,
      currency: 'USD',
      createdAt: DateTime(2026, 1, 1),
    );

    final encrypted = service.encryptPayload(token.toJson());
    expect(encrypted, isNotEmpty);

    final decrypted = service.decryptPayload(encrypted);
    final restored = Token.fromJson(decrypted);
    expect(restored.id, 'tok-1');
    expect(restored.value, 25);
    expect(restored.type, TokenType.voucher);
  });

  test('tampered payload fails decryption', () async {
    final service = EncryptionService();
    await service.init();
    final encrypted = service.encryptPayload({'hello': 'world'});

    // Flip a character to corrupt the envelope.
    final tampered = encrypted.substring(0, encrypted.length - 4) +
        (encrypted.endsWith('A') ? 'B' : 'A') +
        encrypted.substring(encrypted.length - 3);

    expect(() => service.decryptPayload(tampered),
        throwsA(isA<TokenDecryptionException>()));
  });

  test('foreign / garbage payload throws', () async {
    final service = EncryptionService();
    await service.init();
    expect(() => service.decryptPayload('not-a-valid-envelope'),
        throwsA(isA<TokenDecryptionException>()));
  });

  test('sha256Hash is deterministic', () {
    expect(EncryptionService.sha256Hash('123456'),
        EncryptionService.sha256Hash('123456'));
    expect(EncryptionService.sha256Hash('123456'),
        isNot(EncryptionService.sha256Hash('654321')));
  });
}
