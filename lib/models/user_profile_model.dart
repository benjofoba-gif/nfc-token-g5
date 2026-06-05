/// The local user's profile, shown during transfers and editable in settings.
class UserProfile {
  /// UUID generated on first launch.
  String id;

  /// Name shown to other devices during transfers.
  String displayName;

  /// Local path to a chosen avatar image (nullable).
  String? avatarPath;

  /// Default currency applied to newly created tokens.
  String preferredCurrency;

  /// UI language: `en` or `fr`.
  String language;

  /// Whether biometric authentication is enabled.
  bool biometricEnabled;

  /// Whether local notifications are enabled.
  bool notificationsEnabled;

  /// Profile creation timestamp.
  DateTime createdAt;

  UserProfile({
    required this.id,
    required this.displayName,
    this.avatarPath,
    this.preferredCurrency = 'USD',
    this.language = 'en',
    this.biometricEnabled = false,
    this.notificationsEnabled = true,
    required this.createdAt,
  });

  /// Serialises to a JSON-compatible map.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'displayName': displayName,
        'avatarPath': avatarPath,
        'preferredCurrency': preferredCurrency,
        'language': language,
        'biometricEnabled': biometricEnabled,
        'notificationsEnabled': notificationsEnabled,
        'createdAt': createdAt.toIso8601String(),
      };

  /// Reconstructs a [UserProfile] from a JSON map.
  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String,
        displayName: json['displayName'] as String,
        avatarPath: json['avatarPath'] as String?,
        preferredCurrency: (json['preferredCurrency'] as String?) ?? 'USD',
        language: (json['language'] as String?) ?? 'en',
        biometricEnabled: json['biometricEnabled'] as bool? ?? false,
        notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  /// Maps the profile to a SQLite row.
  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'display_name': displayName,
        'avatar_path': avatarPath,
        'preferred_currency': preferredCurrency,
        'language': language,
        'biometric_enabled': biometricEnabled ? 1 : 0,
        'notifications_enabled': notificationsEnabled ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  /// Builds a [UserProfile] from a SQLite row.
  factory UserProfile.fromDbMap(Map<String, dynamic> map) => UserProfile(
        id: map['id'] as String,
        displayName: map['display_name'] as String,
        avatarPath: map['avatar_path'] as String?,
        preferredCurrency: (map['preferred_currency'] as String?) ?? 'USD',
        language: (map['language'] as String?) ?? 'en',
        biometricEnabled: (map['biometric_enabled'] as int? ?? 0) == 1,
        notificationsEnabled: (map['notifications_enabled'] as int? ?? 1) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  /// Returns a copy with the given fields overridden.
  UserProfile copyWith({
    String? id,
    String? displayName,
    String? avatarPath,
    String? preferredCurrency,
    String? language,
    bool? biometricEnabled,
    bool? notificationsEnabled,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      avatarPath: avatarPath ?? this.avatarPath,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
      language: language ?? this.language,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
