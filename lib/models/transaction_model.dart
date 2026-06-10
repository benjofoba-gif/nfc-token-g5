import 'token_model.dart';

/// Whether a transaction was outgoing or incoming.
enum TransferDirection { sent, received }

/// The transport used to complete a transfer.
enum TransferMethod { nfc, bluetooth, wifiDirect, nearbyShare, qrCode }

/// Persistence + display helpers for [TransferDirection].
extension TransferDirectionX on TransferDirection {
  String get storageValue => name;
  String get label => this == TransferDirection.sent ? 'Sent' : 'Received';

  static TransferDirection fromStorage(String value) =>
      TransferDirection.values.firstWhere(
        (e) => e.name == value,
        orElse: () => TransferDirection.sent,
      );
}

/// Persistence + display helpers for [TransferMethod].
extension TransferMethodX on TransferMethod {
  String get storageValue => name;

  String get label {
    switch (this) {
      case TransferMethod.nfc:
        return 'NFC';
      case TransferMethod.bluetooth:
        return 'Bluetooth';
      case TransferMethod.wifiDirect:
        return 'Wi-Fi Direct';
      case TransferMethod.nearbyShare:
        return 'Nearby Share';
      case TransferMethod.qrCode:
        return 'QR Code';
    }
  }

  static TransferMethod fromStorage(String value) =>
      TransferMethod.values.firstWhere(
        (e) => e.name == value,
        orElse: () => TransferMethod.nfc,
      );
}

/// A record of a single token transfer (sent or received).
class Transaction {
  /// UUID v4.
  String id;

  /// Reference to [Token.id].
  String tokenId;

  /// Token type copied at transfer time.
  TokenType tokenType;

  /// Token value copied at transfer time.
  double tokenValue;

  /// Currency copied at transfer time.
  String currency;

  /// Direction of the transfer.
  TransferDirection direction;

  /// Name of the other device.
  String deviceName;

  /// Optional message attached to the transfer.
  String? transferNote;

  /// Exact time of the transfer.
  DateTime timestamp;

  /// Transport used.
  TransferMethod method;

  /// True when the transfer completed fully.
  bool wasSuccessful;

  Transaction({
    required this.id,
    required this.tokenId,
    required this.tokenType,
    required this.tokenValue,
    required this.currency,
    required this.direction,
    required this.deviceName,
    this.transferNote,
    required this.timestamp,
    required this.method,
    this.wasSuccessful = true,
  });

  /// Serialises to a JSON-compatible map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'tokenId': tokenId,
        'tokenType': tokenType.storageValue,
        'tokenValue': tokenValue,
        'currency': currency,
        'direction': direction.storageValue,
        'deviceName': deviceName,
        'transferNote': transferNote,
        'timestamp': timestamp.toIso8601String(),
        'method': method.storageValue,
        'wasSuccessful': wasSuccessful,
      };

  /// Reconstructs a [Transaction] from a JSON map.
  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        id: json['id'] as String,
        tokenId: json['tokenId'] as String,
        tokenType: TokenTypeX.fromStorage(json['tokenType'] as String),
        tokenValue: (json['tokenValue'] as num).toDouble(),
        currency: json['currency'] as String,
        direction:
            TransferDirectionX.fromStorage(json['direction'] as String),
        deviceName: json['deviceName'] as String,
        transferNote: json['transferNote'] as String?,
        timestamp: DateTime.parse(json['timestamp'] as String),
        method: TransferMethodX.fromStorage(json['method'] as String),
        wasSuccessful: json['wasSuccessful'] as bool? ?? true,
      );

  /// Maps the transaction to a SQLite row.
  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'token_id': tokenId,
        'token_type': tokenType.storageValue,
        'token_value': tokenValue,
        'currency': currency,
        'direction': direction.storageValue,
        'device_name': deviceName,
        'transfer_note': transferNote,
        'timestamp': timestamp.toIso8601String(),
        'method': method.storageValue,
        'was_successful': wasSuccessful ? 1 : 0,
      };

  /// Builds a [Transaction] from a SQLite row.
  factory Transaction.fromDbMap(Map<String, dynamic> map) => Transaction(
        id: map['id'] as String,
        tokenId: map['token_id'] as String,
        tokenType: TokenTypeX.fromStorage(map['token_type'] as String),
        tokenValue: (map['token_value'] as num).toDouble(),
        currency: map['currency'] as String,
        direction:
            TransferDirectionX.fromStorage(map['direction'] as String),
        deviceName: map['device_name'] as String,
        transferNote: map['transfer_note'] as String?,
        timestamp: DateTime.parse(map['timestamp'] as String),
        method: TransferMethodX.fromStorage(map['method'] as String),
        wasSuccessful: (map['was_successful'] as int? ?? 1) == 1,
      );

  /// Returns a copy with the given fields overridden.
  Transaction copyWith({
    String? id,
    String? tokenId,
    TokenType? tokenType,
    double? tokenValue,
    String? currency,
    TransferDirection? direction,
    String? deviceName,
    String? transferNote,
    DateTime? timestamp,
    TransferMethod? method,
    bool? wasSuccessful,
  }) {
    return Transaction(
      id: id ?? this.id,
      tokenId: tokenId ?? this.tokenId,
      tokenType: tokenType ?? this.tokenType,
      tokenValue: tokenValue ?? this.tokenValue,
      currency: currency ?? this.currency,
      direction: direction ?? this.direction,
      deviceName: deviceName ?? this.deviceName,
      transferNote: transferNote ?? this.transferNote,
      timestamp: timestamp ?? this.timestamp,
      method: method ?? this.method,
      wasSuccessful: wasSuccessful ?? this.wasSuccessful,
    );
  }
}
