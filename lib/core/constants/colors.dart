import 'package:flutter/material.dart';

/// Centralised colour palette for the NFC Token App.
///
/// Every colour used across the UI is defined here so the design system stays
/// consistent and theming (light/dark + accent swap) is trivial.
class AppColors {
  AppColors._();

  // ── Core surfaces ───────────────────────────────────────────────────────
  /// Light background for a clear, minimal finance interface.
  static const Color background = Color(0xFFF8FAFC);

  /// Surface used for cards and panels.
  static const Color surface = Color(0xFFFFFFFF);

  /// Soft surface variant for stacked containers.
  static const Color surfaceVariant = Color(0xFFF1F5F9);

  // ── Brand colours ───────────────────────────────────────────────────────
  /// Main finance teal used across buttons and highlights.
  static const Color primary = Color(0xFF0F766E);

  /// Light teal for icons and subtle accents.
  static const Color primaryLight = Color(0xFF5EEAD4);

  /// Dark teal for deeper shadows and elevated states.
  static const Color primaryDark = Color(0xFF0B6E5F);

  /// Secondary accent for accessible callouts.
  static const Color accent = Color(0xFF2563EB);

  // ── Semantic colours ──────────────────────────────────────────────────
  /// Green — received / success / balance growth.
  static const Color success = Color(0xFF16A34A);

  /// Gold — warnings and financial alerts.
  static const Color warning = Color(0xFFF59E0B);

  /// Red — error and invalid states.
  static const Color error = Color(0xFFDC2626);

  // ── Text ──────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // ── Lines ─────────────────────────────────────────────────────────────
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE2E8F0);

  // ── Form field specifics ──────────────────────────────────────────────
  static const Color fieldFill = Color(0xFFF8FAFC);
  static const Color fieldBorder = Color(0xFFD9E2EC);

  // ── Distance indicator thresholds ─────────────────────────────────────
  /// Too far (> 3 cm).
  static const Color distanceFar = error;

  /// Getting close (2–3 cm).
  static const Color distanceClose = warning;

  /// In range, safe (< 2 cm).
  static const Color distanceSafe = success;

  // ── Light theme equivalents ───────────────────────────────────────────
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F5F9);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightBorder = Color(0xFFE2E8F0);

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
