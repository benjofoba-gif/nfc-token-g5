import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/services/notification_service.dart';
import '../database/database_helper.dart';
import '../models/token_model.dart';
import '../models/token_template_model.dart';

/// Manages token creation, listing, and lifecycle (expiry / one-time use).
class TokenProvider extends ChangeNotifier {
  TokenProvider({
    DatabaseHelper? db,
    NotificationService? notifications,
  })  : _db = db ?? DatabaseHelper.instance,
        _notifications = notifications;

  final DatabaseHelper _db;
  final NotificationService? _notifications;
  final Uuid _uuid = const Uuid();

  List<Token> _tokens = <Token>[];
  List<TokenTemplate> _templates = <TokenTemplate>[];
  bool _loading = false;

  /// All tokens, newest first.
  List<Token> get tokens => _tokens;

  /// Only valid (non-expired, unused) tokens — eligible for transfer.
  List<Token> get transferableTokens =>
      _tokens.where((t) => t.isValid).toList();

  /// Saved templates.
  List<TokenTemplate> get templates => _templates;

  /// Whether a load is in progress (for skeleton screens).
  bool get loading => _loading;

  /// Loads tokens + templates and runs an expiry check.
  Future<void> load() async {
    _loading = true;
    notifyListeners();
    _tokens = await _db.getAllTokens();
    _templates = await _db.getAllTemplates();
    _loading = false;
    notifyListeners();
  }

  /// Creates and persists a new token, returning it.
  ///
  /// Schedules an expiry warning notification when [expiresAt] is set.
  Future<Token> createToken({
    required TokenType type,
    required double value,
    required String currency,
    String? metadata,
    DateTime? expiresAt,
    bool isOneTimeUse = false,
    String? templateName,
    List<String> tags = const <String>[],
    String colorHex = '#7C3AED',
  }) async {
    final token = Token(
      id: _uuid.v4(),
      type: type,
      value: value,
      currency: currency,
      metadata: metadata,
      createdAt: DateTime.now(),
      expiresAt: expiresAt,
      isOneTimeUse: isOneTimeUse,
      templateName: templateName,
      tags: tags,
      colorHex: colorHex,
    );
    await _db.insertToken(token);
    _tokens = [token, ..._tokens];
    notifyListeners();

    if (expiresAt != null && _notifications != null) {
      await _notifications.scheduleExpiryWarning(
        id: token.id.hashCode & 0x7FFFFFFF,
        type: type,
        value: value,
        currency: currency,
        expiresAt: expiresAt,
      );
    }
    return token;
  }

  /// Marks a one-time token as used.
  Future<void> markUsed(String tokenId, {required bool used}) async {
    final idx = _tokens.indexWhere((t) => t.id == tokenId);
    if (idx == -1) return;
    final updated = _tokens[idx].copyWith(isUsed: used);
    await _db.updateToken(updated);
    _tokens[idx] = updated;
    notifyListeners();
  }

  /// Persists a received token.
  Future<void> addReceivedToken(Token token) async {
    await _db.insertToken(token);
    _tokens = [token, ..._tokens];
    notifyListeners();
  }

  /// Deletes a token.
  Future<void> deleteToken(String id) async {
    await _db.deleteToken(id);
    _tokens.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  /// Deletes every token.
  Future<void> deleteAll() async {
    await _db.deleteAllTokens();
    _tokens = <Token>[];
    notifyListeners();
  }

  // ── Templates ──────────────────────────────────────────────────────────

  /// Saves a new template.
  Future<void> saveTemplate(TokenTemplate template) async {
    await _db.insertTemplate(template);
    _templates = await _db.getAllTemplates();
    notifyListeners();
  }

  /// Deletes a template.
  Future<void> deleteTemplate(String id) async {
    await _db.deleteTemplate(id);
    _templates.removeWhere((t) => t.id == id);
    notifyListeners();
  }
}
