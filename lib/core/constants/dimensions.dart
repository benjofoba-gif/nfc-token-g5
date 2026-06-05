/// Spacing, radius and sizing constants (all multiples of 4px) used to keep
/// layouts consistent throughout the app.
class AppDimens {
  AppDimens._();

  // ── Spacing scale ─────────────────────────────────────────────────────
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  // ── Border radius ─────────────────────────────────────────────────────
  static const double radiusSmall = 8; // chips, badges
  static const double radiusMedium = 12; // form fields, buttons
  static const double radiusLarge = 16; // cards
  static const double radiusXl = 24; // bottom sheets
  static const double radiusFull = 999; // pills, avatars

  // ── Common sizes ──────────────────────────────────────────────────────
  static const double buttonHeight = 52;
  static const double fieldHeight = 56;
  static const double iconSm = 18;
  static const double iconMd = 24;
  static const double iconLg = 32;
  static const double avatarLg = 96;

  /// Hard physical limit for an NFC transfer, in centimetres.
  static const double maxTransferCm = 4.0;
}
