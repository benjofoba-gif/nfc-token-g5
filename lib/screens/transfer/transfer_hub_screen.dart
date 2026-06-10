import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/services/nfc_service.dart';
import '../../models/token_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/token_provider.dart';
import '../../providers/transfer_provider.dart';
import '../../widgets/empty_state.dart';
import 'batch_transfer_screen.dart';
import 'nearby_share_screen.dart';
import 'qr_scan_screen.dart';
import 'transfer_confirm_screen.dart';
import 'transfer_result_screen.dart';

/// The Transfer tab: a hub for sending, receiving and batch transfers, with an
/// NFC-availability banner and a list of transferable tokens.
class TransferHubScreen extends StatefulWidget {
  const TransferHubScreen({super.key});

  @override
  State<TransferHubScreen> createState() => _TransferHubScreenState();
}

class _TransferHubScreenState extends State<TransferHubScreen> {
  final NfcService _nfc = NfcService();
  bool _nfcAvailable = true;

  @override
  void initState() {
    super.initState();
    _checkNfc();
  }

  Future<void> _checkNfc() async {
    final available = await _nfc.isAvailable();
    if (mounted) setState(() => _nfcAvailable = available);
  }

  Future<void> _receive() async {
    final transfer = context.read<TransferProvider>();
    final profile = context.read<ProfileProvider>();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: AppDimens.md),
            Expanded(child: Text('Waiting for a token... hold devices close')),
          ],
        ),
      ),
    );
    final tx = await transfer.receiveViaNfc(
      notificationsEnabled: profile.profile?.notificationsEnabled ?? true,
    );
    if (!mounted) return;
    Navigator.of(context).pop(); // dismiss waiting dialog
    if (tx != null) {
      await _refreshAll();
      _openResult(tx, TransferDirection.received);
    } else {
      _error(transfer.errorMessage ?? 'No token received.');
    }
  }

  Future<void> _scanQr() async {
    final raw = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrScanScreen()),
    );
    if (raw == null || !mounted) return;
    final transfer = context.read<TransferProvider>();
    final profile = context.read<ProfileProvider>();
    final tx = await transfer.receiveViaQr(
      raw,
      notificationsEnabled: profile.profile?.notificationsEnabled ?? true,
    );
    if (!mounted) return;
    if (tx != null) {
      await _refreshAll();
      _openResult(tx, TransferDirection.received);
    } else {
      _error(transfer.errorMessage ?? 'Invalid QR code.');
    }
  }

  Future<void> _refreshAll() async {
    final tokens = context.read<TokenProvider>();
    final history = context.read<HistoryProvider>();
    final analytics = context.read<AnalyticsProvider>();
    final profile = context.read<ProfileProvider>();
    await tokens.load();
    await history.load();
    await analytics.load();
    await profile.refreshContacts();
  }

  void _openResult(Transaction tx, TransferDirection dir) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            TransferResultScreen(transaction: tx, direction: dir),
      ),
    );
  }

  void _error(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  void _send(Token token) {
    if (token.isExpired) {
      _error('This token has expired and cannot be transferred.');
      return;
    }
    if (token.isOneTimeUse && token.isUsed) {
      _error('This token has already been used.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TransferConfirmScreen(token: token)),
    );
  }

  void _sendViaNearbyShare(Token token) {
    if (token.isExpired) {
      _error('This token has expired and cannot be transferred.');
      return;
    }
    if (token.isOneTimeUse && token.isUsed) {
      _error('This token has already been used.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => NearbyShareScreen(token: token)),
    );
  }

  void _receiveViaNearbyShare() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NearbyShareScreen()),
    );
  }

  void _showTokenPickerForWifiDirect() {
    final tokens = context.read<TokenProvider>().transferableTokens;
    if (tokens.isEmpty) {
      _error('No transferable tokens available.');
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => ListView.builder(
        itemCount: tokens.length,
        itemBuilder: (_, index) {
          final token = tokens[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.fromHex(token.colorHex).withValues(alpha: 0.3),
              child: Text(token.type.emoji),
            ),
            title: Text(token.type.label),
            subtitle: Text(token.metadata ?? 'No description'),
            onTap: () {
              Navigator.of(context).pop();
              _sendViaNearbyShare(token);
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.watch<TokenProvider>().transferableTokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Transfert')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.md),
        children: [
          Text('Transfert rapide', style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppDimens.xs),
          Text(
            'Recevez, envoyez et partagez vos jetons en quelques tapotements.',
            style: theme.textTheme.bodyLarge!.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppDimens.lg),
          if (!_nfcAvailable)
            Container(
              margin: const EdgeInsets.only(bottom: AppDimens.lg),
              padding: const EdgeInsets.all(AppDimens.md),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber, color: AppColors.warning),
                  const SizedBox(width: AppDimens.sm),
                  Expanded(
                    child: Text(
                      'NFC indisponible — utilisez le QR ou Nearby pour continuer.',
                      style: theme.textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          Wrap(
            spacing: AppDimens.sm,
            runSpacing: AppDimens.sm,
            children: [
              SizedBox(
                width: MediaQuery.of(context).size.width / 2 - AppDimens.lg,
                child: _actionTile(
                    Icons.move_down, 'Recevoir', AppColors.success, _receive),
              ),
              SizedBox(
                width: MediaQuery.of(context).size.width / 2 - AppDimens.lg,
                child: _actionTile(Icons.qr_code_scanner, 'Scanner QR',
                    AppColors.accent, _scanQr),
              ),
              SizedBox(
                width: MediaQuery.of(context).size.width / 2 - AppDimens.lg,
                child: _actionTile(Icons.send_to_mobile, 'Nearby Send',
                    AppColors.primary, _showTokenPickerForWifiDirect),
              ),
              SizedBox(
                width: MediaQuery.of(context).size.width / 2 - AppDimens.lg,
                child: _actionTile(Icons.download_rounded, 'Nearby Receive',
                    AppColors.primary, _receiveViaNearbyShare),
              ),
              SizedBox(
                width: MediaQuery.of(context).size.width - AppDimens.lg,
                child: _actionTile(
                    Icons.devices,
                    'Transfert de groupe (Wi-Fi Direct)',
                    AppColors.accent,
                    () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const BatchTransferScreen()),
                      );
                    },
                    wide: true),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.lg),
          Text('Jetons prêts à l’envoi', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppDimens.sm),
          if (tokens.isEmpty)
            const EmptyState(
              icon: Icons.nfc,
              title: 'Aucun jeton transférable',
              subtitle: 'Créez un jeton puis envoyez-le via NFC ou QR.',
            )
          else
            ...tokens.map((t) => Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                  ),
                  margin: const EdgeInsets.only(bottom: AppDimens.sm),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.md, vertical: AppDimens.sm),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                    ),
                    tileColor: AppColors.surfaceVariant,
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.fromHex(t.colorHex).withValues(alpha: 0.18),
                      child: Text(t.type.emoji),
                    ),
                    title: Text(t.type.label,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      t.metadata ?? 'Aucune description',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Icon(Icons.send, color: AppColors.primary),
                    onTap: () => _send(t),
                  ),
                )),
        ],
      ),
    );
  }

  Widget _actionTile(
      IconData icon, String label, Color color, VoidCallback onTap,
      {bool wide = false}) {
    return Material(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.md),
          child: wide
              ? Row(children: [
                  Icon(icon, color: color),
                  const SizedBox(width: AppDimens.sm),
                  Text(label,
                      style: TextStyle(
                          color: color, fontWeight: FontWeight.w600)),
                ])
              : Column(children: [
                  Icon(icon, color: color, size: 32),
                  const SizedBox(height: AppDimens.sm),
                  Text(label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: color, fontWeight: FontWeight.w600)),
                ]),
        ),
      ),
    );
  }
}
