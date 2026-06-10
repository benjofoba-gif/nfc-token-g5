/// Whether access was granted or denied.
enum AccessStatus { granted, denied }

extension AccessStatusX on AccessStatus {
  String get storageValue => name;

  String get label => this == AccessStatus.granted ? 'Accès Autorisé' : 'Accès Refusé';

  static AccessStatus fromStorage(String value) => AccessStatus.values.firstWhere(
        (e) => e.name == value,
        orElse: () => AccessStatus.denied,
      );
}

/// A persistent log entry for a badge scan event.
class AccessLog {
  /// UUID v4.
  String id;

  /// The badge user ID that was scanned.
  String badgeId;

  /// Name extracted from badge at scan time.
  String badgeName;

  /// Role extracted from badge at scan time.
  String badgeRole;

  /// Whether access was granted or denied.
  AccessStatus status;

  /// Reason for denial (null if granted).
  String? denialReason;

  /// Precise timestamp of the scan event.
  DateTime timestamp;

  AccessLog({
    required this.id,
    required this.badgeId,
    required this.badgeName,
    required this.badgeRole,
    required this.status,
    this.denialReason,
    required this.timestamp,
  });

  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'badge_id': badgeId,
        'badge_name': badgeName,
        'badge_role': badgeRole,
        'status': status.storageValue,
        'denial_reason': denialReason,
        'timestamp': timestamp.toIso8601String(),
      };

  factory AccessLog.fromDbMap(Map<String, dynamic> map) => AccessLog(
        id: map['id'] as String,
        badgeId: map['badge_id'] as String,
        badgeName: map['badge_name'] as String,
        badgeRole: map['badge_role'] as String,
        status: AccessStatusX.fromStorage(map['status'] as String),
        denialReason: map['denial_reason'] as String?,
        timestamp: DateTime.parse(map['timestamp'] as String),
      );
}
