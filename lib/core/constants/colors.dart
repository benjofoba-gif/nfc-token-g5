import 'package:flutter/material.dart';

/// Centralised colour palette for the NFC Token App.
///
/// Every colour used across the UI is defined here so the design system stays
/// consistent and theming (light/dark + accent swap) is trivial.
class AppColors {
  AppColors._();

  // ── Core dark surfaces ────────────────────────────────────────────────
  /// Deep dark navy used as the global scaffold background.
  static const Color background = Color(0xFF0D0B1E);

  /// Elevated card / sheet background.
  static const Color surface = Color(0xFF1A183A);

  /// Slightly darker surface variant for nested containers.
  static const Color surfaceVariant = Color(0xFF12103A);

  // ── Brand purples ─────────────────────────────────────────────────────
  /// Main brand purple.
  static const Color primary = Color(0xFF7C3AED);

  /// Light purple for text / icons on dark surfaces.
  static const Color primaryLight = Color(0xFFA78BFA);

  /// Deep purple used for shadows / pressed states.
  static const Color primaryDark = Color(0xFF4C1D95);

  // ── Semantic colours ──────────────────────────────────────────────────
  /// Blue accent for NFC / Bluetooth elements.
  static const Color accent = Color(0xFF3B82F6);

  /// Green — received / valid / success.
  static const Color success = Color(0xFF10B981);

  /// Amber — expiry / caution.
  static const Color warning = Color(0xFFF59E0B);

  /// Red — sent / invalid / error.
  static const Color error = Color(0xFFEF4444);

  // ── Text ──────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textMuted = Color(0xFF6B7280);

  // ── Lines ─────────────────────────────────────────────────────────────
  static const Color border = Color(0xFF2E2D52);
  static const Color divider = Color(0xFF1E1E3F);

  // ── Form field specifics ──────────────────────────────────────────────
  static const Color fieldFill = Color(0xFF1A183A);
  static const Color fieldBorder = Color(0xFF3730A3);

  // ── Distance indicator thresholds ─────────────────────────────────────
  /// Too far (> 3 cm).
  static const Color distanceFar = error;

  /// Getting close (2–3 cm).
  static const Color distanceClose = warning;

  /// In range, safe (< 2 cm).
  static const Color distanceSafe = success;

  // ── Light theme equivalents ───────────────────────────────────────────
  static const Color lightBackground = Color(0xFFF5F4FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEDEBFA);
  static const Color lightTextPrimary = Color(0xFF14122B);
  static const Color lightTextSecondary = Color(0xFF55546B);
  static const Color lightBorder = Color(0xFFD9D7EC);

  /// Accent colour options exposed in Settings.
  static const Map<String, Color> accentOptions = <String, Color>{
    'Purple': primary,
    'Blue': accent,
    'Green': success,
    'Teal': Color(0xFF14B8A6),
    'Orange': Color(0xFFF97316),
    'Pink': Color(0xFFEC4899),
  };

  /// Token card skin colours offered on the create screen.
  static const Map<String, Color> tokenSkins = <String, Color>{
    'Purple': Color(0xFF7C3AED),
    'Blue': Color(0xFF3B82F6),
    'Green': Color(0xFF10B981),
    'Orange': Color(0xFFF97316),
    'Pink': Color(0xFFEC4899),
    'Teal': Color(0xFF14B8A6),
  };

  /// Parses a `#RRGGBB` hex string into a [Color]; falls back to [primary].
  static Color fromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length != 6) return primary;
    final value = int.tryParse('FF$cleaned', radix: 16);
    return value == null ? primary : Color(value);
  }

  /// Converts a [Color] to a `#RRGGBB` hex string.
  static String toHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}
