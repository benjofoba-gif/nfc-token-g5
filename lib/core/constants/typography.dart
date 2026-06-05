import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Text styles for the app, based on the Inter font family.
///
/// Colours are intentionally omitted here so the active [ThemeData] can supply
/// them; callers may override via `.copyWith(color: ...)` when needed.
class AppText {
  AppText._();

  static TextStyle get heading1 =>
      GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w700);

  static TextStyle get heading2 =>
      GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700);

  static TextStyle get heading3 =>
      GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600);

  static TextStyle get body1 =>
      GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400);

  static TextStyle get body2 =>
      GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400);

  static TextStyle get caption =>
      GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w400);

  static TextStyle get button =>
      GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600);

  /// Monospace style used for token IDs.
  static const TextStyle mono =
      TextStyle(fontSize: 13, fontFamily: 'monospace');

  /// Builds the full Inter [TextTheme] for a given base colour.
  static TextTheme textTheme(Color color) {
    return TextTheme(
      displayLarge: heading1.copyWith(color: color),
      headlineMedium: heading2.copyWith(color: color),
      titleLarge: heading3.copyWith(color: color),
      bodyLarge: body1.copyWith(color: color),
      bodyMedium: body2.copyWith(color: color),
      labelSmall: caption.copyWith(color: color),
      labelLarge: button.copyWith(color: color),
    );
  }
}
