import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/transaction_model.dart';
import '../../providers/history_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/token_provider.dart';
import '../../widgets/profile_avatar.dart';
import '../settings/settings_screen.dart';
import 'edit_profile_screen.dart';

/// User profile: header, stats, edit entry, contacts list and settings access.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    final contacts = context.watch<ProfileProvider>().contacts;
    final tokensCreated = context.watch<TokenProvider>().tokens.length;
    final history = context.watch<HistoryProvider>();
    final sent = history.all
        .where((t) => t.direction == TransferDirection.sent)
        .length;
    final received = history.all
        .where((t) => t.direction == TransferDirection.received)
        .length;

    if (profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.md),
        children: [
          Center(
            child: Column(
              children: [
                ProfileAvatar(
                    name: profile.displayName,
                    imagePath: profile.avatarPath,
                    size: AppDimens.avatarLg),
                const SizedBox(height: AppDimens.md),
                Text(profile.displayName,
                    style: Theme.of(context).textTheme.displayLarge),
                Text('Member since ${DateFormatter.date(profile.createdAt)}',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.lg),
          Row(
            children: [
              _stat('Created', tokensCreated),
              _stat('Sent', sent),
              _stat('Received', received),
            ],
          ),
          const SizedBox(height: AppDimens.lg),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
            ),
            icon: const Icon(Icons.edit),
            label: const Text('Edit Profile'),
          ),
          const SizedBox(height: AppDimens.lg),
          Text('Contacts', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppDimens.sm),
          if (contacts.isEmpty)
            const Text('No contacts yet — they are added after transfers.',
                style: TextStyle(color: AppColors.textSecondary))
          else
            ...contacts.map((c) => Dismissible(
                  key: ValueKey(c.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: AppColors.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: AppDimens.lg),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) =>
                      context.read<ProfileProvider>().deleteContact(c.id),
                  child: Card(
                    child: ListTile(
                      leading:
                          CircleAvatar(child: Text(c.nickname.characters.first)),
                      title: Text(c.nickname),
                      subtitle: Text(
                          '${c.deviceName} · ${c.transferCount} transfers'),
                      trailing: Text(DateFormatter.relative(c.lastSeen),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  Widget _stat(String label, int value) {
    return Expanded(
      child: Column(
        children: [
          Text('$value',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
