/// A saved transfer partner (another device), created automatically when a
/// transfer completes and editable in the profile screen.
class Contact {
  /// UUID.
  String id;

  /// Raw device name of the other device.
  String deviceName;

  /// User-assigned friendly name.
  String nickname;

  /// Number of transfers exchanged with this device.
  int transferCount;

  /// Timestamp of the most recent transfer.
  DateTime lastSeen;

  Contact({
    required this.id,
    required this.deviceName,
    required this.nickname,
    this.transferCount = 0,
    required this.lastSeen,
  });

  /// Serialises to a JSON-compatible map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'deviceName': deviceName,
        'nickname': nickname,
        'transferCount': transferCount,
        'lastSeen': lastSeen.toIso8601String(),
      };

  /// Reconstructs a [Contact] from a JSON map.
  factory Contact.fromJson(Map<String, dynamic> json) => Contact(
        id: json['id'] as String,
        deviceName: json['deviceName'] as String,
        nickname: json['nickname'] as String,
        transferCount: json['transferCount'] as int? ?? 0,
        lastSeen: DateTime.parse(json['lastSeen'] as String),
      );

  /// Maps the contact to a SQLite row.
  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'device_name': deviceName,
        'nickname': nickname,
        'transfer_count': transferCount,
        'last_seen': lastSeen.toIso8601String(),
      };

  /// Builds a [Contact] from a SQLite row.
  factory Contact.fromDbMap(Map<String, dynamic> map) => Contact(
        id: map['id'] as String,
        deviceName: map['device_name'] as String,
        nickname: map['nickname'] as String,
        transferCount: map['transfer_count'] as int? ?? 0,
        lastSeen: DateTime.parse(map['last_seen'] as String),
      );

  /// Returns a copy with the given fields overridden.
  Contact copyWith({
    String? id,
    String? deviceName,
    String? nickname,
    int? transferCount,
    DateTime? lastSeen,
  }) {
    return Contact(
      id: id ?? this.id,
      deviceName: deviceName ?? this.deviceName,
      nickname: nickname ?? this.nickname,
      transferCount: transferCount ?? this.transferCount,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}
