import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/constants/colors.dart';

/// Holds the active [ThemeMode] and accent colour, persisting both to secure
/// storage so the choice survives restarts.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _modeKey = 'theme_mode';
  static const _accentKey = 'accent_name';

  ThemeMode _mode = ThemeMode.dark;
  String _accentName = 'Purple';

  /// Current theme mode (defaults to dark).
  ThemeMode get mode => _mode;

  /// Whether dark mode is active.
  bool get isDark => _mode == ThemeMode.dark;

  /// Name of the selected accent colour.
  String get accentName => _accentName;

  /// The resolved accent [Color].
  Color get accent => AppColors.accentOptions[_accentName] ?? AppColors.primary;

  /// Loads persisted preferences.
  Future<void> load() async {
    final mode = await _storage.read(key: _modeKey);
    final accent = await _storage.read(key: _accentKey);
    if (mode == 'light') _mode = ThemeMode.light;
    if (accent != null && AppColors.accentOptions.containsKey(accent)) {
      _accentName = accent;
    }
    notifyListeners();
  }

  /// Toggles between light and dark mode.
  Future<void> toggleDark(bool dark) async {
    _mode = dark ? ThemeMode.dark : ThemeMode.light;
    await _storage.write(key: _modeKey, value: dark ? 'dark' : 'light');
    notifyListeners();
  }

  /// Sets the accent colour by name (one of [AppColors.accentOptions]).
  Future<void> setAccent(String name) async {
    if (!AppColors.accentOptions.containsKey(name)) return;
    _accentName = name;
    await _storage.write(key: _accentKey, value: name);
    notifyListeners();
  }
}
