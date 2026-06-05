import 'dart:convert';

/// The category of a token, displayed with an icon/emoji in the UI.
enum TokenType { voucher, loyalty, discount, bonus }

/// Extension helpers for [TokenType] (label, emoji, persistence).
extension TokenTypeX on TokenType {
  /// Human-friendly capitalised label, e.g. `Voucher`.
  String get label {
    switch (this) {
      case TokenType.voucher:
        return 'Voucher';
      case TokenType.loyalty:
        return 'Loyalty';
      case TokenType.discount:
        return 'Discount';
      case TokenType.bonus:
        return 'Bonus';
    }
  }

  /// Emoji shown beside the label in dropdowns and cards.
  String get emoji {
    switch (this) {
      case TokenType.voucher:
        return '📦';
      case TokenType.loyalty:
        return '⭐';
      case TokenType.discount:
        return '🏷';
      case TokenType.bonus:
        return '🎁';
    }
  }

  /// Stable string used for DB / JSON persistence.
  String get storageValue => name;

  /// Parses a stored string back into a [TokenType], defaulting to voucher.
  static TokenType fromStorage(String value) {
    return TokenType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TokenType.voucher,
    );
  }
}

/// A digital token that can be created, stored and transferred peer-to-peer.
class Token {
  /// UUID v4 generated at creation time.
  String id;

  /// Token category.
  TokenType type;

  /// Monetary value; must be greater than 0.
  double value;

  /// ISO currency code (default `USD`).
  String currency;

  /// Optional description, max 200 chars.
  String? metadata;

  /// Timestamp set automatically on creation.
  DateTime createdAt;

  /// Optional expiry date (nullable).
  DateTime? expiresAt;

  /// If true, the token is deleted/marked used after the first transfer.
  bool isOneTimeUse;

  /// Marks whether a one-time token has already been spent.
  bool isUsed;

  /// Name of the template this token was created from, if any.
  String? templateName;

  /// Custom labels, e.g. `["birthday", "vip"]`.
  List<String> tags;

  /// Card skin colour as a `#RRGGBB` hex string.
  String colorHex;

  Token({
    required this.id,
    required this.type,
    required this.value,
    this.currency = 'USD',
    this.metadata,
    required this.createdAt,
    this.expiresAt,
    this.isOneTimeUse = false,
    this.isUsed = false,
    this.templateName,
    this.tags = const <String>[],
    this.colorHex = '#7C3AED',
  });

  /// True when an expiry date is set and has already passed.
  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  /// True when the token can still be used/transferred.
  bool get isValid => !isExpired && !(isOneTimeUse && isUsed);

  /// Serialises to a JSON-compatible map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'type': type.storageValue,
        'value': value,
        'currency': currency,
        'metadata': metadata,
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt?.toIso8601String(),
        'isOneTimeUse': isOneTimeUse,
        'isUsed': isUsed,
        'templateName': templateName,
        'tags': tags,
        'colorHex': colorHex,
      };

  /// Reconstructs a [Token] from a JSON map.
  factory Token.fromJson(Map<String, dynamic> json) => Token(
        id: json['id'] as String,
        type: TokenTypeX.fromStorage(json['type'] as String),
        value: (json['value'] as num).toDouble(),
        currency: (json['currency'] as String?) ?? 'USD',
        metadata: json['metadata'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        expiresAt: json['expiresAt'] == null
            ? null
            : DateTime.parse(json['expiresAt'] as String),
        isOneTimeUse: json['isOneTimeUse'] as bool? ?? false,
        isUsed: json['isUsed'] as bool? ?? false,
        templateName: json['templateName'] as String?,
        tags: (json['tags'] as List<dynamic>? ?? <dynamic>[])
            .map((e) => e.toString())
            .toList(),
        colorHex: (json['colorHex'] as String?) ?? '#7C3AED',
      );

  /// Maps the token to a SQLite row.
  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'type': type.storageValue,
        'value': value,
        'currency': currency,
        'metadata': metadata,
        'created_at': createdAt.toIso8601String(),
        'expires_at': expiresAt?.toIso8601String(),
        'is_one_time': isOneTimeUse ? 1 : 0,
        'is_used': isUsed ? 1 : 0,
        'template_name': templateName,
        'tags': jsonEncode(tags),
        'color_hex': colorHex,
      };

  /// Builds a [Token] from a SQLite row.
  factory Token.fromDbMap(Map<String, dynamic> map) => Token(
        id: map['id'] as String,
        type: TokenTypeX.fromStorage(map['type'] as String),
        value: (map['value'] as num).toDouble(),
        currency: (map['currency'] as String?) ?? 'USD',
        metadata: map['metadata'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
        expiresAt: map['expires_at'] == null
            ? null
            : DateTime.parse(map['expires_at'] as String),
        isOneTimeUse: (map['is_one_time'] as int? ?? 0) == 1,
        isUsed: (map['is_used'] as int? ?? 0) == 1,
        templateName: map['template_name'] as String?,
        tags: _decodeTags(map['tags']),
        colorHex: (map['color_hex'] as String?) ?? '#7C3AED',
      );

  static List<String> _decodeTags(Object? raw) {
    if (raw == null) return <String>[];
    try {
      final decoded = jsonDecode(raw as String);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {/* fall through */}
    return <String>[];
  }

  /// Returns a copy with the given fields overridden.
  Token copyWith({
    String? id,
    TokenType? type,
    double? value,
    String? currency,
    String? metadata,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isOneTimeUse,
    bool? isUsed,
    String? templateName,
    List<String>? tags,
    String? colorHex,
  }) {
    return Token(
      id: id ?? this.id,
      type: type ?? this.type,
      value: value ?? this.value,
      currency: currency ?? this.currency,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isOneTimeUse: isOneTimeUse ?? this.isOneTimeUse,
      isUsed: isUsed ?? this.isUsed,
      templateName: templateName ?? this.templateName,
      tags: tags ?? this.tags,
      colorHex: colorHex ?? this.colorHex,
    );
  }
}
