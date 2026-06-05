import 'package:flutter_test/flutter_test.dart';
import 'package:nfc_token_app/database/database_helper.dart';
import 'package:nfc_token_app/models/contact_model.dart';
import 'package:nfc_token_app/models/token_model.dart';
import 'package:nfc_token_app/models/transaction_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  // Route sqflite through the in-memory FFI factory for tests.
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  final db = DatabaseHelper.instance;

  setUp(() async {
    await db.wipeAll();
  });

  Token sampleToken({String id = 'k1', bool oneTime = false}) => Token(
        id: id,
        type: TokenType.voucher,
        value: 10,
        currency: 'USD',
        createdAt: DateTime(2026, 1, 1),
        isOneTimeUse: oneTime,
      );

  group('Token CRUD', () {
    test('insert + getById + getAll', () async {
      await db.insertToken(sampleToken());
      final fetched = await db.getTokenById('k1');
      expect(fetched, isNotNull);
      expect(fetched!.value, 10);
      expect((await db.getAllTokens()).length, 1);
    });

    test('update', () async {
      await db.insertToken(sampleToken());
      await db.updateToken(sampleToken().copyWith(value: 42));
      expect((await db.getTokenById('k1'))!.value, 42);
    });

    test('delete + deleteAll', () async {
      await db.insertToken(sampleToken(id: 'a'));
      await db.insertToken(sampleToken(id: 'b'));
      await db.deleteToken('a');
      expect((await db.getAllTokens()).length, 1);
      await db.deleteAllTokens();
      expect((await db.getAllTokens()), isEmpty);
    });
  });

  group('Transaction CRUD', () {
    Transaction tx(String id, TransferDirection dir) => Transaction(
          id: id,
          tokenId: 'k1',
          tokenType: TokenType.voucher,
          tokenValue: 10,
          currency: 'USD',
          direction: dir,
          deviceName: 'Pixel',
          timestamp: DateTime(2026, 1, 1),
          method: TransferMethod.nfc,
        );

    test('insert + filter by direction', () async {
      await db.insertTransaction(tx('t1', TransferDirection.sent));
      await db.insertTransaction(tx('t2', TransferDirection.received));
      expect((await db.getAllTransactions()).length, 2);
      expect(
          (await db.getTransactionsByDirection(TransferDirection.sent)).length,
          1);
    });

    test('delete + deleteAll', () async {
      await db.insertTransaction(tx('t1', TransferDirection.sent));
      await db.deleteTransaction('t1');
      expect(await db.getAllTransactions(), isEmpty);
    });
  });

  group('Profile', () {
    test('getOrCreate then update', () async {
      final profile = await db.getOrCreateProfile();
      expect(profile.displayName, isNotEmpty);
      await db.updateProfile(profile..displayName = 'Renamed');
      final again = await db.getOrCreateProfile();
      expect(again.displayName, 'Renamed');
    });
  });

  group('Contacts', () {
    test('updateContactTransferCount creates then increments', () async {
      final first = await db.updateContactTransferCount('Galaxy');
      expect(first.transferCount, 1);
      final second = await db.updateContactTransferCount('Galaxy');
      expect(second.transferCount, 2);
      expect((await db.getAllContacts()).length, 1);
    });

    test('insert + delete', () async {
      await db.insertContact(Contact(
        id: 'c1',
        deviceName: 'iPad',
        nickname: 'Office',
        lastSeen: DateTime(2026, 1, 1),
      ));
      expect((await db.getAllContacts()).length, 1);
      await db.deleteContact('c1');
      expect(await db.getAllContacts(), isEmpty);
    });
  });
}
