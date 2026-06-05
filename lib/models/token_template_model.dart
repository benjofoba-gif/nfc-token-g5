import 'token_model.dart';

/// A reusable preset for quickly creating tokens with common settings.
class TokenTemplate {
  /// UUID.
  String id;

  /// Display name of the template.
  String name;

  /// Default token type.
  TokenType type;

  /// Default value.
  double value;

  /// Default currency.
  String currency;

  /// Optional default metadata/description.
  String? metadata;

  /// Optional default card colour hex.
  String? colorHex;

  TokenTemplate({
    required this.id,
    required this.name,
    required this.type,
    required this.value,
    this.currency = 'USD',
    this.metadata,
    this.colorHex,
  });

  /// Maps the template to a SQLite row.
  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'name': name,
        'type': type.storageValue,
        'value': value,
        'currency': currency,
        'metadata': metadata,
        'color_hex': colorHex,
      };

  /// Builds a [TokenTemplate] from a SQLite row.
  factory TokenTemplate.fromDbMap(Map<String, dynamic> map) => TokenTemplate(
        id: map['id'] as String,
        name: map['name'] as String,
        type: TokenTypeX.fromStorage(map['type'] as String),
        value: (map['value'] as num).toDouble(),
        currency: (map['currency'] as String?) ?? 'USD',
        metadata: map['metadata'] as String?,
        colorHex: map['color_hex'] as String?,
      );
}
