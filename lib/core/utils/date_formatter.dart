import 'package:intl/intl.dart';

/// Helpers for formatting [DateTime] values consistently across the app.
class DateFormatter {
  DateFormatter._();

  /// e.g. `Jun 5, 2026`.
  static String date(DateTime dt) => DateFormat.yMMMd().format(dt);

  /// e.g. `Jun 5, 2026 · 2:30 PM`.
  static String dateTime(DateTime dt) =>
      '${DateFormat.yMMMd().format(dt)} · ${DateFormat.jm().format(dt)}';

  /// e.g. `2:30 PM`.
  static String time(DateTime dt) => DateFormat.jm().format(dt);

  /// Short weekday label, e.g. `Mon`.
  static String weekday(DateTime dt) => DateFormat.E().format(dt);

  /// Relative description such as `Just now`, `5m ago`, `Yesterday`.
  static String relative(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return date(dt);
  }
}
