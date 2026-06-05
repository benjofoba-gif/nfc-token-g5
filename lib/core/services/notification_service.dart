import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../models/token_model.dart';
import '../utils/currency_formatter.dart';

/// Centralises all local-notification setup and triggering.
///
/// Notifications are fully local (offline) and gated by per-type toggles stored
/// in the user profile / settings. Honour the master toggle before calling any
/// `show*` method.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialised = false;

  static const String _channelId = 'nfc_token_app_channel';
  static const String _channelName = 'Token Transfers';
  static const String _channelDesc =
      'Notifications for token transfers and expiry reminders';

  /// Initialises plugin settings and timezone data. Safe to call repeatedly.
  Future<void> init() async {
    if (_initialised) return;
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _initialised = true;
  }

  /// Requests OS notification permission (Android 13+ / iOS).
  Future<void> requestPermissions() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

  Future<void> _show(String title, String body) async {
    await init();
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      _details,
    );
  }

  /// "Token Received 📥" notification.
  Future<void> showReceived({
    required TokenType type,
    required double value,
    required String currency,
    required String deviceName,
  }) {
    return _show(
      'Token Received 📥',
      'You received a ${type.label} worth '
          '${CurrencyFormatter.format(value, currency)} from $deviceName',
    );
  }

  /// "Token Sent ✅" notification.
  Future<void> showSent({
    required TokenType type,
    required double value,
    required String currency,
    required String deviceName,
  }) {
    return _show(
      'Token Sent ✅',
      'Your ${type.label} worth '
          '${CurrencyFormatter.format(value, currency)} was sent to $deviceName',
    );
  }

  /// Schedules an expiry warning 24h before [expiresAt].
  Future<void> scheduleExpiryWarning({
    required int id,
    required TokenType type,
    required double value,
    required String currency,
    required DateTime expiresAt,
  }) async {
    await init();
    final fireAt = expiresAt.subtract(const Duration(hours: 24));
    if (fireAt.isBefore(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id,
      'Token Expiring Soon ⚠️',
      'Your ${type.label} token worth '
          '${CurrencyFormatter.format(value, currency)} expires tomorrow',
      tz.TZDateTime.from(fireAt, tz.local),
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Cancels every scheduled/active notification.
  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
