import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:uuid/uuid.dart';

import '../models/access_log_model.dart';
import '../models/badge_user_model.dart';
import '../models/contact_model.dart';
import '../models/token_model.dart';
import '../models/token_template_model.dart';
import '../models/transaction_model.dart';
import '../models/user_profile_model.dart';

/// Singleton wrapper around the app's SQLite database.
///
/// Exposes typed CRUD methods for tokens, transactions, the user profile,
/// contacts and token templates. All persistence is local (offline-only).
class DatabaseHelper {
  DatabaseHelper._internal();

  /// Shared instance.
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _dbName = 'nfc_token_app.db';
  static const int _dbVersion = 2;

  Database? _db;

  /// Lazily opens (and creates if needed) the database.
  Future<Database> get database async {
    return _db ??= await _open();
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  /// Overrides the database for testing (e.g. an in-memory ffi instance).
  // ignore: use_setters_to_change_properties
  void overrideDatabaseForTesting(Database db) => _db = db;

  /// Creates all tables on first run.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tokens (
        id            TEXT PRIMARY KEY,
        type          TEXT NOT NULL,
        value         REAL NOT NULL,
        currency      TEXT NOT NULL DEFAULT 'USD',
        metadata      TEXT,
        created_at    TEXT NOT NULL,
        expires_at    TEXT,
        is_one_time   INTEGER NOT NULL DEFAULT 0,
        is_used       INTEGER NOT NULL DEFAULT 0,
        template_name TEXT,
        tags          TEXT,
        color_hex     TEXT NOT NULL DEFAULT '#7C3AED'
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id             TEXT PRIMARY KEY,
        token_id       TEXT NOT NULL,
        token_type     TEXT NOT NULL,
        token_value    REAL NOT NULL,
        currency       TEXT NOT NULL,
        direction      TEXT NOT NULL,
        device_name    TEXT NOT NULL,
        transfer_note  TEXT,
        timestamp      TEXT NOT NULL,
        method         TEXT NOT NULL,
        was_successful INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE user_profile (
        id                    TEXT PRIMARY KEY,
        display_name          TEXT NOT NULL,
        avatar_path           TEXT,
        preferred_currency    TEXT DEFAULT 'USD',
        language              TEXT DEFAULT 'en',
        biometric_enabled     INTEGER DEFAULT 0,
        notifications_enabled INTEGER DEFAULT 1,
        created_at            TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE contacts (
        id             TEXT PRIMARY KEY,
        device_name    TEXT NOT NULL,
        nickname       TEXT NOT NULL,
        transfer_count INTEGER DEFAULT 0,
        last_seen      TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE token_templates (
        id        TEXT PRIMARY KEY,
        name      TEXT NOT NULL,
        type      TEXT NOT NULL,
        value     REAL NOT NULL,
        currency  TEXT NOT NULL,
        metadata  TEXT,
        color_hex TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE badge_users (
        id         TEXT PRIMARY KEY,
        nom        TEXT NOT NULL,
        prenom     TEXT NOT NULL,
        role       TEXT NOT NULL,
        is_encoded INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE access_logs (
        id            TEXT PRIMARY KEY,
        badge_id      TEXT NOT NULL,
        badge_name    TEXT NOT NULL,
        badge_role    TEXT NOT NULL,
        status        TEXT NOT NULL,
        denial_reason TEXT,
        timestamp     TEXT NOT NULL
      )
    ''');
  }

  /// Handles schema migrations between database versions.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE badge_users (
          id         TEXT PRIMARY KEY,
          nom        TEXT NOT NULL,
          prenom     TEXT NOT NULL,
          role       TEXT NOT NULL,
          is_encoded INTEGER NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE access_logs (
          id            TEXT PRIMARY KEY,
          badge_id      TEXT NOT NULL,
          badge_name    TEXT NOT NULL,
          badge_role    TEXT NOT NULL,
          status        TEXT NOT NULL,
          denial_reason TEXT,
          timestamp     TEXT NOT NULL
        )
      ''');
    }
  }

  // ── Tokens ──────────────────────────────────────────────────────────────

  /// Inserts a token (replacing any existing row with the same id).
  Future<void> insertToken(Token token) async {
    final db = await database;
    await db.insert('tokens', token.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Returns the token with [id] or `null` if not found.
  Future<Token?> getTokenById(String id) async {
    final db = await database;
    final rows = await db.query('tokens', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Token.fromDbMap(rows.first);
  }

  /// Returns all tokens, newest first.
  Future<List<Token>> getAllTokens() async {
    final db = await database;
    final rows = await db.query('tokens', orderBy: 'created_at DESC');
    return rows.map(Token.fromDbMap).toList();
  }

  /// Updates an existing token.
  Future<void> updateToken(Token token) async {
    final db = await database;
    await db.update('tokens', token.toDbMap(),
        where: 'id = ?', whereArgs: [token.id]);
  }

  /// Deletes the token with [id].
  Future<void> deleteToken(String id) async {
    final db = await database;
    await db.delete('tokens', where: 'id = ?', whereArgs: [id]);
  }

  /// Deletes every token.
  Future<void> deleteAllTokens() async {
    final db = await database;
    await db.delete('tokens');
  }

  // ── Transactions ─────────────────────────────────────────────────────────

  /// Inserts a transaction record.
  Future<void> insertTransaction(Transaction tx) async {
    final db = await database;
    await db.insert('transactions', tx.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Returns all transactions, newest first.
  Future<List<Transaction>> getAllTransactions() async {
    final db = await database;
    final rows = await db.query('transactions', orderBy: 'timestamp DESC');
    return rows.map(Transaction.fromDbMap).toList();
  }

  /// Returns transactions filtered by [direction], newest first.
  Future<List<Transaction>> getTransactionsByDirection(
      TransferDirection direction) async {
    final db = await database;
    final rows = await db.query('transactions',
        where: 'direction = ?',
        whereArgs: [direction.storageValue],
        orderBy: 'timestamp DESC');
    return rows.map(Transaction.fromDbMap).toList();
  }

  /// Deletes the transaction with [id].
  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Deletes every transaction.
  Future<void> deleteAllTransactions() async {
    final db = await database;
    await db.delete('transactions');
  }

  // ── User profile ──────────────────────────────────────────────────────────

  /// Returns the existing profile or creates a default one on first launch.
  Future<UserProfile> getOrCreateProfile() async {
    final db = await database;
    final rows = await db.query('user_profile', limit: 1);
    if (rows.isNotEmpty) return UserProfile.fromDbMap(rows.first);

    final profile = UserProfile(
      id: const Uuid().v4(),
      displayName: 'My Device',
      createdAt: DateTime.now(),
    );
    await db.insert('user_profile', profile.toDbMap());
    return profile;
  }

  /// Updates the user profile.
  Future<void> updateProfile(UserProfile profile) async {
    final db = await database;
    await db.update('user_profile', profile.toDbMap(),
        where: 'id = ?', whereArgs: [profile.id]);
  }

  // ── Contacts ───────────────────────────────────────────────────────────────

  /// Inserts a contact (replacing on id conflict).
  Future<void> insertContact(Contact contact) async {
    final db = await database;
    await db.insert('contacts', contact.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Returns all contacts, most recently seen first.
  Future<List<Contact>> getAllContacts() async {
    final db = await database;
    final rows = await db.query('contacts', orderBy: 'last_seen DESC');
    return rows.map(Contact.fromDbMap).toList();
  }

  /// Returns the contact matching a raw [deviceName], or `null`.
  Future<Contact?> getContactByDevice(String deviceName) async {
    final db = await database;
    final rows = await db.query('contacts',
        where: 'device_name = ?', whereArgs: [deviceName], limit: 1);
    if (rows.isEmpty) return null;
    return Contact.fromDbMap(rows.first);
  }

  /// Increments the transfer count for [deviceName], creating the contact if
  /// it does not yet exist. Returns the updated/created contact.
  Future<Contact> updateContactTransferCount(String deviceName) async {
    final existing = await getContactByDevice(deviceName);
    final now = DateTime.now();
    if (existing == null) {
      final contact = Contact(
        id: const Uuid().v4(),
        deviceName: deviceName,
        nickname: deviceName,
        transferCount: 1,
        lastSeen: now,
      );
      await insertContact(contact);
      return contact;
    }
    final updated = existing.copyWith(
      transferCount: existing.transferCount + 1,
      lastSeen: now,
    );
    final db = await database;
    await db.update('contacts', updated.toDbMap(),
        where: 'id = ?', whereArgs: [updated.id]);
    return updated;
  }

  /// Deletes the contact with [id].
  Future<void> deleteContact(String id) async {
    final db = await database;
    await db.delete('contacts', where: 'id = ?', whereArgs: [id]);
  }

  // ── Templates ──────────────────────────────────────────────────────────────

  /// Inserts a token template.
  Future<void> insertTemplate(TokenTemplate template) async {
    final db = await database;
    await db.insert('token_templates', template.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Returns all templates ordered by name.
  Future<List<TokenTemplate>> getAllTemplates() async {
    final db = await database;
    final rows = await db.query('token_templates', orderBy: 'name ASC');
    return rows.map(TokenTemplate.fromDbMap).toList();
  }

  /// Deletes the template with [id].
  Future<void> deleteTemplate(String id) async {
    final db = await database;
    await db.delete('token_templates', where: 'id = ?', whereArgs: [id]);
  }

  // ── Maintenance ──────────────────────────────────────────────────────────

  /// Wipes every table (used by the "Reset App" nuclear option).
  Future<void> wipeAll() async {
    final db = await database;
    await db.delete('tokens');
    await db.delete('transactions');
    await db.delete('contacts');
    await db.delete('token_templates');
    await db.delete('user_profile');
    await db.delete('badge_users');
    await db.delete('access_logs');
  }

  // ── Badge Users ──────────────────────────────────────────────────────────

  /// Inserts a badge user (replacing on id conflict).
  Future<void> insertBadgeUser(BadgeUser user) async {
    final db = await database;
    await db.insert('badge_users', user.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Returns all badge users, newest first.
  Future<List<BadgeUser>> getAllBadgeUsers() async {
    final db = await database;
    final rows = await db.query('badge_users', orderBy: 'created_at DESC');
    return rows.map(BadgeUser.fromDbMap).toList();
  }

  /// Returns a badge user by id, or null.
  Future<BadgeUser?> getBadgeUserById(String id) async {
    final db = await database;
    final rows = await db.query('badge_users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return BadgeUser.fromDbMap(rows.first);
  }

  /// Updates a badge user.
  Future<void> updateBadgeUser(BadgeUser user) async {
    final db = await database;
    await db.update('badge_users', user.toDbMap(),
        where: 'id = ?', whereArgs: [user.id]);
  }

  /// Deletes a badge user by id.
  Future<void> deleteBadgeUser(String id) async {
    final db = await database;
    await db.delete('badge_users', where: 'id = ?', whereArgs: [id]);
  }

  // ── Access Logs ──────────────────────────────────────────────────────────

  /// Inserts an access log.
  Future<void> insertAccessLog(AccessLog log) async {
    final db = await database;
    await db.insert('access_logs', log.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Returns all access logs, newest first.
  Future<List<AccessLog>> getAllAccessLogs() async {
    final db = await database;
    final rows = await db.query('access_logs', orderBy: 'timestamp DESC');
    return rows.map(AccessLog.fromDbMap).toList();
  }

  /// Returns access logs filtered by status, newest first.
  Future<List<AccessLog>> getAccessLogsByStatus(AccessStatus status) async {
    final db = await database;
    final rows = await db.query('access_logs',
        where: 'status = ?',
        whereArgs: [status.storageValue],
        orderBy: 'timestamp DESC');
    return rows.map(AccessLog.fromDbMap).toList();
  }

  /// Returns access logs sorted by timestamp ascending (oldest first).
  Future<List<AccessLog>> getAccessLogsAscending() async {
    final db = await database;
    final rows = await db.query('access_logs', orderBy: 'timestamp ASC');
    return rows.map(AccessLog.fromDbMap).toList();
  }

  /// Purges all access logs.
  Future<void> deleteAllAccessLogs() async {
    final db = await database;
    await db.delete('access_logs');
  }
}
