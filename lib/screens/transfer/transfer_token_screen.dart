import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../models/token_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/token_provider.dart';
import '../../providers/transfer_provider.dart';
import '../../widgets/distance_indicator.dart';
import '../../widgets/nfc_animation.dart';
import 'transfer_result_screen.dart';

/// Module 2 — the live NFC transfer screen enforcing the 4 cm rule.
///
/// Shows two phone illustrations with a pulsing NFC wave, the live distance
/// indicator, and a token preview. Runs the [TransferProvider.sendViaNfc] flow.
class TransferTokenScreen extends StatefulWidget {
  final Token token;
  final String? note;
  const TransferTokenScreen({super.key, required this.token, this.note});

  @override
  State<TransferTokenScreen> createState() => _TransferTokenScreenState();
}

class _TransferTokenScreenState extends State<TransferTokenScreen> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (_started) return;
    _started = true;
    final transfer = context.read<TransferProvider>();
    final profile = context.read<ProfileProvider>();
    final senderName = profile.profile?.displayName ?? 'My Device';
    final notificationsEnabled =
        profile.profile?.notificationsEnabled ?? true;

    final tx = await transfer.sendViaNfc(
      widget.token,
      senderName: senderName,
      note: widget.note,
      notificationsEnabled: notificationsEnabled,
    );

    if (!mounted) return;
    if (tx != null) {
      // Refresh dependent state.
      final tokens = context.read<TokenProvider>();
      final history = context.read<HistoryProvider>();
      final analytics = context.read<AnalyticsProvider>();
      await tokens.load();
      await history.load();
      await analytics.load();
      await profile.refreshContacts();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => TransferResultScreen(
            transaction: tx,
            direction: TransferDirection.sent,
            allowUndo: true,
          ),
        ),
      );
    }
    setState(() {}); // reflect failure state
  }

  @override
  void dispose() {
    context.read<TransferProvider>().reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transfer = context.watch<TransferProvider>();
    final state = transfer.state;
    final failed = state == TransferState.timeout ||
        state == TransferState.error;

    return Scaffold(
      appBar: AppBar(title: const Text('NFC Transfer')),
      body: Padding(
        padding: const EdgeInsets.all(AppDimens.lg),
        child: Column(
          children: [
            const SizedBox(height: AppDimens.md),
            // Two phones with NFC wave between them.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.phone_iphone,
                    size: 56, color: AppColors.textSecondary),
                NfcAnimation(
                  size: 120,
                  color: transfer.inRange
                      ? AppColors.success
                      : AppColors.accent,
                ),
                const Icon(Icons.phone_android,
                    size: 56, color: AppColors.textSecondary),
              ],
            ),
            const SizedBox(height: AppDimens.md),
            Text(
              failed
                  ? (transfer.errorMessage ?? 'Transfer failed')
                  : state == TransferState.transferring
                      ? 'Transferring...'
                      : 'Bring the devices closer',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: failed ? AppColors.error : AppColors.textPrimary),
            ),
            const SizedBox(height: AppDimens.xl),
            if (!failed) DistanceIndicator(distance: transfer.distance),
            if (state == TransferState.transferring) ...[
              const SizedBox(height: AppDimens.lg),
              const CircularProgressIndicator(),
            ],
            const Spacer(),
            _tokenPreview(),
            const SizedBox(height: AppDimens.md),
            if (failed)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: AppDimens.sm),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        transfer.reset();
                        _started = false;
                        _start();
                      },
                      child: const Text('Try Again'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _tokenPreview() {
    return Container(
      padding: const EdgeInsets.all(AppDimens.md),
      decoration: BoxDecoration(
        color: AppColors.fromHex(widget.token.colorHex).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
      ),
      child: Row(
        children: [
          Text(widget.token.type.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: AppDimens.sm),
          Text('${widget.token.type.label} token',
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
