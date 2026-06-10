import 'dart:convert';

/// Role of a badge user.
enum BadgeRole { admin, staff, visitor, vip }

extension BadgeRoleX on BadgeRole {
  String get storageValue => name;

  String get label {
    switch (this) {
      case BadgeRole.admin:
        return 'Administrateur';
      case BadgeRole.staff:
        return 'Personnel';
      case BadgeRole.visitor:
        return 'Visiteur';
      case BadgeRole.vip:
        return 'VIP';
    }
  }

  static BadgeRole fromStorage(String value) => BadgeRole.values.firstWhere(
        (e) => e.name == value,
        orElse: () => BadgeRole.visitor,
      );
}

/// A user enrolled in the system whose data is written to an NFC badge.
class BadgeUser {
  /// Unique identifier (e.g. matricule, employee ID).
  String id;

  /// Last name.
  String nom;

  /// First name.
  String prenom;

  /// Access role.
  BadgeRole role;

  /// Whether this user's badge has been encoded.
  bool isEncoded;

  /// When the user was enrolled.
  DateTime createdAt;

  BadgeUser({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.role,
    this.isEncoded = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'nom': nom,
        'prenom': prenom,
        'role': role.storageValue,
        'isEncoded': isEncoded,
        'createdAt': createdAt.toIso8601String(),
      };

  factory BadgeUser.fromJson(Map<String, dynamic> json) => BadgeUser(
        id: json['id'] as String,
        nom: json['nom'] as String,
        prenom: json['prenom'] as String,
        role: BadgeRoleX.fromStorage(json['role'] as String),
        isEncoded: json['isEncoded'] as bool? ?? false,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'nom': nom,
        'prenom': prenom,
        'role': role.storageValue,
        'is_encoded': isEncoded ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory BadgeUser.fromDbMap(Map<String, dynamic> map) => BadgeUser(
        id: map['id'] as String,
        nom: map['nom'] as String,
        prenom: map['prenom'] as String,
        role: BadgeRoleX.fromStorage(map['role'] as String),
        isEncoded: (map['is_encoded'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  /// NDEF payload written to the badge: JSON serialized as a String.
  String toNdefPayload() => '{"id":"$id","nom":"$nom","prenom":"$prenom","role":"${role.storageValue}"}';

  /// Parses an NDEF text payload back into a BadgeUser (without createdAt/isEncoded).
  static BadgeUser? fromNdefPayload(String raw) {
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return BadgeUser(
        id: json['id'] as String,
        nom: json['nom'] as String,
        prenom: json['prenom'] as String,
        role: BadgeRoleX.fromStorage(json['role'] as String? ?? 'visitor'),
        createdAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  BadgeUser copyWith({
    String? id,
    String? nom,
    String? prenom,
    BadgeRole? role,
    bool? isEncoded,
    DateTime? createdAt,
  }) =>
      BadgeUser(
        id: id ?? this.id,
        nom: nom ?? this.nom,
        prenom: prenom ?? this.prenom,
        role: role ?? this.role,
        isEncoded: isEncoded ?? this.isEncoded,
        createdAt: createdAt ?? this.createdAt,
      );
}
