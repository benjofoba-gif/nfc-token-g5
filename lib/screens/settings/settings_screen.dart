import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/services/export_service.dart';
import '../../database/database_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/token_provider.dart';

/// App settings: appearance, security, notifications, data management, about.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    context.read<AuthProvider>().canUseBiometrics().then((v) {
      if (mounted) setState(() => _biometricAvailable = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final profile = context.watch<ProfileProvider>();
    final p = profile.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _header('Appearance'),
          SwitchListTile(
            title: const Text('Dark Mode'),
            value: theme.isDark,
            activeThumbColor: AppColors.primary,
            onChanged: theme.toggleDark,
          ),
          ListTile(
            title: const Text('Accent Color'),
            subtitle: Text(theme.accentName),
            trailing: Wrap(
              spacing: 6,
              children: AppColors.accentOptions.entries.map((e) {
                final selected = e.key == theme.accentName;
                return GestureDetector(
                  onTap: () => theme.setAccent(e.key),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: e.value,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: selected ? Colors.white : Colors.transparent,
                          width: 2),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          if (p != null)
            ListTile(
              title: const Text('Language'),
              subtitle: Text(p.language == 'fr' ? 'Français' : 'English'),
              trailing: DropdownButton<String>(
                value: p.language,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'fr', child: Text('Français')),
                ],
                onChanged: (v) => profile
                    .updateProfile(p.copyWith(language: v ?? p.language)),
              ),
            ),
          _header('Security'),
          ListTile(
            leading: const Icon(Icons.password),
            title: const Text('Change PIN'),
            onTap: _changePin,
          ),
          if (_biometricAvailable && p != null)
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint),
              title: const Text('Enable Biometrics'),
              value: p.biometricEnabled,
              activeThumbColor: AppColors.primary,
              onChanged: (v) {
                profile.updateProfile(p.copyWith(biometricEnabled: v));
                context.read<AuthProvider>().setBiometricEnabled(v);
              },
            ),
          _header('Notifications'),
          if (p != null)
            SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Enable Notifications'),
              subtitle: const Text('Transfer + expiry alerts'),
              value: p.notificationsEnabled,
              activeThumbColor: AppColors.primary,
              onChanged: (v) =>
                  profile.updateProfile(p.copyWith(notificationsEnabled: v)),
            ),
          _header('Data Management'),
          ListTile(
            leading: const Icon(Icons.ios_share),
            title: const Text('Export All Data'),
            onTap: () =>
                ExportService().exportCsv(context.read<HistoryProvider>().all),
          ),
          ListTile(
            leading: const Icon(Icons.delete_sweep, color: AppColors.warning),
            title: const Text('Purge Transaction History'),
            onTap: _purgeHistory,
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: AppColors.warning),
            title: const Text('Delete All Tokens'),
            onTap: _deleteTokens,
          ),
          ListTile(
            leading: const Icon(Icons.restart_alt, color: AppColors.error),
            title: const Text('Reset App'),
            subtitle: const Text('Wipes everything including your PIN'),
            onTap: _resetApp,
          ),
          _header('About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('NFC Token App'),
            subtitle: Text('Version 1.0.0 · ICT218 Project'),
          ),
          const ListTile(
            leading: Icon(Icons.school_outlined),
            title: Text('Course'),
            subtitle: Text('ICT218 — Offline peer-to-peer token transfers'),
          ),
          const SizedBox(height: AppDimens.lg),
        ],
      ),
    );
  }

  Widget _header(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppDimens.md, AppDimens.lg, AppDimens.md, AppDimens.sm),
        child: Text(title,
            style: const TextStyle(
                color: AppColors.primaryLight,
                fontWeight: FontWeight.w700,
                fontSize: 13)),
      );

  Future<void> _changePin() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _pinField(currentCtrl, 'Current PIN'),
            const SizedBox(height: AppDimens.sm),
            _pinField(newCtrl, 'New 6-digit PIN'),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Update')),
        ],
      ),
    );
    if (ok != true) return;
    // ignore: use_build_context_synchronously
    final auth = context.read<AuthProvider>();
    final changed = await auth.changePin(currentCtrl.text, newCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(changed
          ? 'PIN updated successfully'
          : 'Could not change PIN — check your current PIN'),
    ));
  }

  Widget _pinField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      obscureText: true,
      keyboardType: TextInputType.number,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, counterText: ''),
    );
  }

  Future<void> _purgeHistory() async {
    final history = context.read<HistoryProvider>();
    final confirmed = await _confirm(
        'Purge history?',
        'This will permanently delete all ${history.count} transactions. '
            'This cannot be undone.',
        'Delete All');
    if (confirmed) await history.deleteAll();
  }

  Future<void> _deleteTokens() async {
    final confirmed = await _confirm('Delete all tokens?',
        'Every token will be permanently removed.', 'Delete All');
    if (confirmed && mounted) {
      await context.read<TokenProvider>().deleteAll();
    }
  }

  Future<void> _resetApp() async {
    final confirmed = await _confirm(
        'Reset app?',
        'This erases ALL tokens, transactions, contacts, settings and your '
            'PIN. The app will return to first-launch state.',
        'Reset Everything');
    if (!confirmed) return;
    await DatabaseHelper.instance.wipeAll();
    if (mounted) await context.read<AuthProvider>().clearPin();
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                Text(action, style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
