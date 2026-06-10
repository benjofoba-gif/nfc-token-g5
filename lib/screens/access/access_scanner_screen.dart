import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/services/nfc_service.dart';
import '../../database/database_helper.dart';
import '../../models/access_log_model.dart';
import '../../models/badge_user_model.dart';

/// Module 2 — Mode Scanner / Lecture (Contrôle d'Accès).
class AccessScannerScreen extends StatefulWidget {
  const AccessScannerScreen({super.key});

  @override
  State<AccessScannerScreen> createState() => _AccessScannerScreenState();
}

class _AccessScannerScreenState extends State<AccessScannerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  BadgeUser? _lastUser;
  AccessStatus? _lastStatus;
  String? _denialReason;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _startScanning();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    NfcService().stopSession();
    super.dispose();
  }

  Future<void> _startScanning() async {
    final nfcAvailable = await NfcService().isAvailable();
    if (!nfcAvailable) {
      setState(() {
        _lastStatus = AccessStatus.denied;
        _denialReason = 'NFC non disponible sur cet appareil';
      });
      return;
    }

    setState(() {
      _lastUser = null;
      _lastStatus = null;
      _denialReason = null;
    });

    try {
      await NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          final ndef = Ndef.from(tag);
          final cached = ndef?.cachedMessage;
          if (cached == null || cached.records.isEmpty) {
            _processAccess(null);
            return;
          }
          for (final record in cached.records) {
            final text = _decodeTextRecord(record);
            if (text != null) {
              final user = BadgeUser.fromNdefPayload(text);
              if (user != null) {
                _processAccess(user);
                return;
              }
            }
          }
          _processAccess(null);
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _lastStatus = AccessStatus.denied;
          _denialReason = 'Erreur de session NFC';
        });
      }
    }
  }

  String? _decodeTextRecord(NdefRecord record) {
    if (record.payload.isEmpty) return null;
    final payload = record.payload;
    final langLength = payload.first & 0x3F;
    if (payload.length <= 1 + langLength) return null;
    return String.fromCharCodes(payload.sublist(1 + langLength));
  }

  void _processAccess(BadgeUser? user) {
    final now = DateTime.now();
    if (user == null) {
      _logAndShow(
        badgeId: 'INCONNU', badgeName: 'Inconnu', badgeRole: 'N/A',
        status: AccessStatus.denied, reason: 'Badge non reconnu',
        user: null, now: now,
      );
      return;
    }
    _validateUser(user).then((valid) {
      _logAndShow(
        badgeId: user.id, badgeName: '${user.prenom} ${user.nom}',
        badgeRole: user.role.storageValue,
        status: valid ? AccessStatus.granted : AccessStatus.denied,
        reason: valid ? null : 'Usager non enregistré dans le système',
        user: user, now: now,
      );
    });
  }

  Future<bool> _validateUser(BadgeUser user) async {
    final dbUser = await DatabaseHelper.instance.getBadgeUserById(user.id);
    return dbUser != null && dbUser.isEncoded;
  }

  void _logAndShow({
    required String badgeId, required String badgeName,
    required String badgeRole, required AccessStatus status,
    String? reason, BadgeUser? user, required DateTime now,
  }) {
    DatabaseHelper.instance.insertAccessLog(AccessLog(
      id: const Uuid().v4(), badgeId: badgeId, badgeName: badgeName,
      badgeRole: badgeRole, status: status, denialReason: reason,
      timestamp: now,
    ));
    if (mounted) {
      setState(() {
        _lastUser = user; _lastStatus = status; _denialReason = reason;
      });
    }
  }

  void _reset() {
    NfcService().stopSession();
    _startScanning();
  }

  @override
  Widget build(BuildContext context) {
    final hasResult = _lastStatus != null;
    final isGranted = _lastStatus == AccessStatus.granted;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contrôle d\'Accès'),
        actions: [
          if (hasResult) IconButton(icon: const Icon(Icons.refresh), onPressed: _reset),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        color: hasResult
            ? (isGranted ? AppColors.success : AppColors.error).withValues(alpha: 0.08)
            : Colors.transparent,
        child: Center(child: hasResult ? _buildResult(isGranted) : _buildWaiting()),
      ),
    );
  }

  Widget _buildWaiting() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) => Transform.scale(
            scale: 1.0 + _pulseController.value * 0.15, child: child,
          ),
          child: Container(
            width: 160, height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.15),
              border: Border.all(color: AppColors.primary, width: 3),
            ),
            child: const Icon(Icons.nfc, size: 80, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: AppDimens.xl),
        Text('Approchez votre badge',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppColors.primary, fontWeight: FontWeight.w700)),
        const SizedBox(height: AppDimens.sm),
        const Text('En attente de scan NFC...', style: TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildResult(bool isGranted) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 160, height: 160,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (isGranted ? AppColors.success : AppColors.error).withValues(alpha: 0.2),
            border: Border.all(color: isGranted ? AppColors.success : AppColors.error, width: 4),
          ),
          child: Icon(isGranted ? Icons.check_circle : Icons.cancel,
            size: 80, color: isGranted ? AppColors.success : AppColors.error),
        ),
        const SizedBox(height: AppDimens.xl),
        Text(isGranted ? 'ACCÈS AUTORISÉ' : 'ACCÈS REFUSÉ',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: isGranted ? AppColors.success : AppColors.error, fontWeight: FontWeight.w800)),
        if (_lastUser != null) ...[
          const SizedBox(height: AppDimens.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.lg, vertical: AppDimens.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8)],
            ),
            child: Column(children: [
              Text('${_lastUser!.prenom} ${_lastUser!.nom}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('ID: ${_lastUser!.id}', style: const TextStyle(color: AppColors.textSecondary)),
              Text('Rôle: ${_lastUser!.role.label}',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
            ]),
          ),
        ],
        if (_denialReason != null) ...[
          const SizedBox(height: AppDimens.sm),
          Text(_denialReason!, style: TextStyle(
            color: AppColors.error.withValues(alpha: 0.8), fontStyle: FontStyle.italic)),
        ],
        const SizedBox(height: AppDimens.xl),
        ElevatedButton.icon(
          onPressed: _reset, icon: const Icon(Icons.nfc),
          label: const Text('Scanner un autre badge')),
      ],
    );
  }
}
