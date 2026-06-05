import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/services/bluetooth_service.dart';
import 'core/services/encryption_service.dart';
import 'core/services/nfc_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/wifi_direct_service.dart';
import 'providers/analytics_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/history_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/token_provider.dart';
import 'providers/transfer_provider.dart';

/// App entry point. Initialises shared services and wires up all providers
/// before launching [NfcTokenApp].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Shared singletons.
  final encryption = EncryptionService();
  await encryption.init();

  final notifications = NotificationService();
  await notifications.init();

  final nfc = NfcService();
  final bluetooth = BluetoothService();
  final wifiDirect = WifiDirectService();

  // Load persisted profile + theme up front so the first frame is correct.
  final themeProvider = ThemeProvider();
  await themeProvider.load();

  final profileProvider = ProfileProvider();
  await profileProvider.load();

  final authProvider = AuthProvider();
  await authProvider.bootstrap(
    biometricEnabled: profileProvider.profile?.biometricEnabled ?? false,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: profileProvider),
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(
          create: (_) => TokenProvider(notifications: notifications),
        ),
        ChangeNotifierProvider(create: (_) => HistoryProvider()),
        ChangeNotifierProvider(create: (_) => AnalyticsProvider()),
        ChangeNotifierProvider(
          create: (_) => TransferProvider(
            nfc: nfc,
            encryption: encryption,
            notifications: notifications,
            bluetooth: bluetooth,
            wifiDirect: wifiDirect,
          ),
        ),
        Provider<NotificationService>.value(value: notifications),
      ],
      child: const NfcTokenApp(),
    ),
  );
}
