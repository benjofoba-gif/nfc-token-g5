import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nfc_manager/nfc_manager.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/services/nfc_service.dart';
import '../../database/database_helper.dart';
import '../../models/badge_user_model.dart';

/// Module 1 — Mode Enrôlement / Écriture (Espace Administrateur).
///
/// L'admin saisit les informations d'un usager (ID, Nom, Prénom, Rôle),
/// puis clique sur « Encoder le Badge » pour écrire les données sur un tag NFC
/// au format NDEF Text (JSON sérialisé).
class EnrollmentScreen extends StatefulWidget {
  const EnrollmentScreen({super.key});

  @override
  State<EnrollmentScreen> createState() => _EnrollmentScreenState();
}

class _EnrollmentScreenState extends State<EnrollmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idController = TextEditingController();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  BadgeRole _selectedRole = BadgeRole.visitor;

  bool _isWriting = false;
  String? _statusMessage;
  bool? _writeSuccess;

  List<BadgeUser> _enrolledUsers = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    final users = await DatabaseHelper.instance.getAllBadgeUsers();
    if (mounted) setState(() => _enrolledUsers = users);
  }

  @override
  void dispose() {
    _idController.dispose();
    _nomController.dispose();
    _prenomController.dispose();
    super.dispose();
  }

  Future<void> _encodeBadge() async {
    if (!_formKey.currentState!.validate()) return;

    final nfcAvailable = await NfcService().isAvailable();
    if (!nfcAvailable) {
      setState(() {
        _statusMessage = 'NFC non disponible sur cet appareil';
        _writeSuccess = false;
      });
      return;
    }

    setState(() {
      _isWriting = true;
      _statusMessage = 'Approchez le badge NFC...';
      _writeSuccess = null;
    });

    final user = BadgeUser(
      id: _idController.text.trim(),
      nom: _nomController.text.trim(),
      prenom: _prenomController.text.trim(),
      role: _selectedRole,
      isEncoded: true,
      createdAt: DateTime.now(),
    );

    final payload = user.toNdefPayload();

    try {
      final completer = Completer<bool>();
      await NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          try {
            final ndef = Ndef.from(tag);
            if (ndef == null || !ndef.isWritable) {
              if (!completer.isCompleted) completer.complete(false);
              return;
            }
            final message = NdefMessage([
              NdefRecord.createText(payload),
            ]);
            await ndef.write(message);
            if (!completer.isCompleted) completer.complete(true);
          } catch (_) {
            if (!completer.isCompleted) completer.complete(false);
          }
        },
      );

      final success = await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => false,
      );

      await NfcManager.instance.stopSession();
      // ignore: unawaited_futures

      if (success) {
        await DatabaseHelper.instance.insertBadgeUser(user);
        await _loadUsers();
        setState(() {
          _statusMessage = 'Badge encodé avec succès !';
          _writeSuccess = true;
        });
        _idController.clear();
        _nomController.clear();
        _prenomController.clear();
      } else {
        setState(() {
          _statusMessage = 'Échec de l\'écriture. Badge non inscriptible ?';
          _writeSuccess = false;
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Erreur : $e';
        _writeSuccess = false;
      });
    } finally {
      setState(() => _isWriting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enrôlement / Écriture')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimens.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Form ──────────────────────────────────────────────────────
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimens.md),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _idController,
                        decoration: const InputDecoration(
                          labelText: 'Identifiant unique *',
                          prefixIcon: Icon(Icons.badge),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Champ requis' : null,
                      ),
                      const SizedBox(height: AppDimens.sm),
                      TextFormField(
                        controller: _nomController,
                        decoration: const InputDecoration(
                          labelText: 'Nom *',
                          prefixIcon: Icon(Icons.person),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Champ requis' : null,
                      ),
                      const SizedBox(height: AppDimens.sm),
                      TextFormField(
                        controller: _prenomController,
                        decoration: const InputDecoration(
                          labelText: 'Prénom *',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Champ requis' : null,
                      ),
                      const SizedBox(height: AppDimens.sm),
                      DropdownButtonFormField<BadgeRole>(
                        initialValue: _selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'Rôle',
                          prefixIcon: Icon(Icons.admin_panel_settings),
                        ),
                        items: BadgeRole.values
                            .map((r) => DropdownMenuItem(
                                  value: r,
                                  child: Text(r.label),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedRole = v!),
                      ),
                      const SizedBox(height: AppDimens.lg),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isWriting ? null : _encodeBadge,
                          icon: _isWriting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.nfc),
                          label: Text(_isWriting
                              ? 'Encodage en cours...'
                              : 'Encoder le Badge'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Status feedback ──────────────────────────────────────────
            if (_statusMessage != null) ...[
              const SizedBox(height: AppDimens.md),
              Container(
                padding: const EdgeInsets.all(AppDimens.md),
                decoration: BoxDecoration(
                  color: (_writeSuccess == true
                          ? AppColors.success
                          : AppColors.error)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
                ),
                child: Row(
                  children: [
                    Icon(
                      _writeSuccess == true
                          ? Icons.check_circle
                          : Icons.error_outline,
                      color: _writeSuccess == true
                          ? AppColors.success
                          : AppColors.error,
                    ),
                    const SizedBox(width: AppDimens.sm),
                    Expanded(
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(
                          color: _writeSuccess == true
                              ? AppColors.success
                              : AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ── Enrolled users list ──────────────────────────────────────
            const SizedBox(height: AppDimens.lg),
            Text('Usagers enregistrés',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppDimens.sm),
            if (_enrolledUsers.isEmpty)
              const Text('Aucun usager enregistré.',
                  style: TextStyle(color: AppColors.textSecondary))
            else
              ..._enrolledUsers.map((u) => Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.15),
                        child: Icon(
                          u.isEncoded ? Icons.nfc : Icons.person,
                          color: AppColors.primary,
                        ),
                      ),
                      title: Text('${u.prenom} ${u.nom}'),
                      subtitle: Text(
                          'ID: ${u.id} · ${u.role.label}${u.isEncoded ? ' ✅ Encodé' : ''}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: AppColors.error),
                        onPressed: () async {
                          await DatabaseHelper.instance
                              .deleteBadgeUser(u.id);
                          _loadUsers();
                        },
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
