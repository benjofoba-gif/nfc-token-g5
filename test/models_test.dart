import 'package:flutter_test/flutter_test.dart';
import 'package:nfc_token_app/models/contact_model.dart';
import 'package:nfc_token_app/models/token_model.dart';
import 'package:nfc_token_app/models/transaction_model.dart';
import 'package:nfc_token_app/models/user_profile_model.dart';

void main() {
  group('Token', () {
    Token sample() => Token(
          id: 'abc',
          type: TokenType.discount,
          value: 12.5,
          currency: 'EUR',
          metadata: 'desc',
          createdAt: DateTime(2026, 1, 1),
          expiresAt: DateTime(2026, 2, 1),
          isOneTimeUse: true,
          tags: const ['vip', 'birthday'],
          colorHex: '#3B82F6',
        );

    test('toJson/fromJson round-trips', () {
      final original = sample();
      final restored = Token.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.type, TokenType.discount);
      expect(restored.value, 12.5);
      expect(restored.currency, 'EUR');
      expect(restored.tags, ['vip', 'birthday']);
      expect(restored.isOneTimeUse, true);
      expect(restored.colorHex, '#3B82F6');
    });

    test('toDbMap/fromDbMap round-trips', () {
      final original = sample();
      final restored = Token.fromDbMap(original.toDbMap());
      expect(restored.id, original.id);
      expect(restored.tags, original.tags);
      expect(restored.expiresAt, original.expiresAt);
    });

    test('isExpired is true for past expiry', () {
      final token = sample().copyWith(expiresAt: DateTime(2000));
      expect(token.isExpired, true);
      expect(token.isValid, false);
    });

    test('isValid is false for used one-time token', () {
      final token = sample().copyWith(
          expiresAt: DateTime(2999), isOneTimeUse: true, isUsed: true);
      expect(token.isExpired, false);
      expect(token.isValid, false);
    });

    test('copyWith overrides only given fields', () {
      final token = sample();
      final copy = token.copyWith(value: 99);
      expect(copy.value, 99);
      expect(copy.id, token.id);
    });
  });

  group('Transaction', () {
    test('toJson/fromJson round-trips', () {
      final tx = Transaction(
        id: 't1',
        tokenId: 'k1',
        tokenType: TokenType.bonus,
        tokenValue: 5,
        currency: 'USD',
        direction: TransferDirection.received,
        deviceName: 'Pixel',
        timestamp: DateTime(2026, 3, 3),
        method: TransferMethod.qrCode,
      );
      final restored = Transaction.fromJson(tx.toJson());
      expect(restored.direction, TransferDirection.received);
      expect(restored.method, TransferMethod.qrCode);
      expect(restored.tokenType, TokenType.bonus);
    });
  });

  group('UserProfile', () {
    test('db map round-trips', () {
      final profile = UserProfile(
        id: 'u1',
        displayName: 'Diallo',
        preferredCurrency: 'XAF',
        language: 'fr',
        biometricEnabled: true,
        createdAt: DateTime(2026, 1, 1),
      );
      final restored = UserProfile.fromDbMap(profile.toDbMap());
      expect(restored.displayName, 'Diallo');
      expect(restored.preferredCurrency, 'XAF');
      expect(restored.biometricEnabled, true);
    });
  });

  group('Contact', () {
    test('db map round-trips', () {
      final c = Contact(
        id: 'c1',
        deviceName: 'Galaxy',
        nickname: 'Sam',
        transferCount: 3,
        lastSeen: DateTime(2026, 5, 5),
      );
      final restored = Contact.fromDbMap(c.toDbMap());
      expect(restored.nickname, 'Sam');
      expect(restored.transferCount, 3);
    });
  });
}
