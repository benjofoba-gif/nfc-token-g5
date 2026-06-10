import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../models/token_model.dart';
import '../../models/transaction_model.dart';
import '../../models/transfer_state_model.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/token_provider.dart';
import '../../providers/transfer_provider.dart';
import '../../widgets/nfc_animation.dart';

/// Screen for 2-phase NFC + Wi-Fi Direct token transfer.
///
/// Phase 1: NFC handshake as proximity trigger (4 cm)
/// Phase 2: Wi-Fi Direct discovery, connection, and encrypted transfer
class WifiDirectTransferScreen extends StatefulWidget {
  final Token? token; // null for receive mode
  final String? note;
  const WifiDirectTransferScreen({super.key, this.token, this.note});

  @override
  State<WifiDirectTransferScreen> createState() => _WifiDirectTransferScreenState();
}

class _WifiDirectTransferScreenState extends State<WifiDirectTransferScreen> {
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

    if (widget.token != null) {
      // Send mode
      await transfer.sendViaWifiDirect2Phase(widget.token!);
    } else {
      // Receive mode
      await transfer.receiveViaWifiDirect2Phase();
    }

    if (!mounted) return;

    final orchestratorState = transfer.orchestratorState;
    if (orchestratorState.isSuccess) {
      // Refresh dependent state
      final tokens = context.read<TokenProvider>();
      final history = context.read<HistoryProvider>();
      final analytics = context.read<AnalyticsProvider>();
      final profile = context.read<ProfileProvider>();
      await tokens.load();
      await history.load();
      await analytics.load();
      await profile.refreshContacts();
      if (!mounted) return;

      final direction = widget.token != null
          ? TransferDirection.sent
          : TransferDirection.received;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => _WifiDirectSuccessScreen(
            direction: direction,
            token: widget.token,
            receivedToken: orchestratorState.receivedToken,
            otherDeviceName: orchestratorState.otherDeviceName,
          ),
        ),
      );
    }
    setState(() {});
  }

  @override
  void dispose() {
    context.read<TransferProvider>().cancelWifiDirect2Phase();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transfer = context.watch<TransferProvider>();
    final state = transfer.orchestratorState.phase;
    final progress = transfer.orchestratorState.progress;
    final errorMessage = transfer.orchestratorState.errorMessage;
    final failed = state == TransferPhase.error;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.token != null ? 'Send Token' : 'Receive Token'),
        actions: [
          if (state != TransferPhase.idle && state != TransferPhase.success)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                transfer.cancelWifiDirect2Phase();
                Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppDimens.lg),
        child: Column(
          children: [
            const SizedBox(height: AppDimens.md),
            _buildPhaseContent(state, progress, failed, errorMessage),
            const Spacer(),
            if (widget.token != null) _tokenPreview(),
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
                        transfer.cancelWifiDirect2Phase();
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

  Widget _buildPhaseContent(
    TransferPhase phase,
    double progress,
    bool failed,
    String? errorMessage,
  ) {
    switch (phase) {
      case TransferPhase.idle:
        return const SizedBox.shrink();

      case TransferPhase.waitingForNfc:
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.phone_iphone,
                    size: 56, color: AppColors.textSecondary),
                NfcAnimation(
                  size: 120,
                  color: AppColors.accent,
                ),
                const Icon(Icons.phone_android,
                    size: 56, color: AppColors.textSecondary),
              ],
            ),
            const SizedBox(height: AppDimens.md),
            Text(
              'Hold phones together (4 cm)',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimens.sm),
            Text(
              'NFC tap starts the transfer',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        );

      case TransferPhase.discovering:
        return Column(
          children: [
            const SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(strokeWidth: 4),
            ),
            const SizedBox(height: AppDimens.md),
            Text(
              'Scanning for device...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimens.sm),
            Text(
              'Make sure the other phone has the app open',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        );

      case TransferPhase.connectingWifi:
        return Column(
          children: [
            const Icon(Icons.wifi, size: 80, color: AppColors.accent),
            const SizedBox(height: AppDimens.md),
            Text(
              'Connecting via Wi-Fi Direct...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimens.sm),
            const LinearProgressIndicator(),
          ],
        );

      case TransferPhase.transferring:
        return Column(
          children: [
            const Icon(Icons.swap_horiz, size: 80, color: AppColors.success),
            const SizedBox(height: AppDimens.md),
            Text(
              'Transferring token...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimens.md),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: AppDimens.sm),
            Text(
              '${(progress * 100).toInt()}%',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        );

      case TransferPhase.success:
        return Column(
          children: [
            const Icon(Icons.check_circle, size: 80, color: AppColors.success),
            const SizedBox(height: AppDimens.md),
            Text(
              'Transfer complete!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.success,
                  ),
            ),
          ],
        );

      case TransferPhase.error:
        return Column(
          children: [
            const Icon(Icons.error_outline, size: 80, color: AppColors.error),
            const SizedBox(height: AppDimens.md),
            Text(
              errorMessage ?? 'Transfer failed',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.error,
                  ),
            ),
          ],
        );
    }
  }

  Widget _tokenPreview() {
    if (widget.token == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(AppDimens.md),
      decoration: BoxDecoration(
        color: AppColors.fromHex(widget.token!.colorHex).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
      ),
      child: Row(
        children: [
          Text(widget.token!.type.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: AppDimens.sm),
          Text('${widget.token!.type.label} token',
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Success screen shown after Wi-Fi Direct transfer completes.
class _WifiDirectSuccessScreen extends StatelessWidget {
  final TransferDirection direction;
  final Token? token; // sent token
  final Token? receivedToken; // received token
  final String? otherDeviceName;

  const _WifiDirectSuccessScreen({
    required this.direction,
    this.token,
    this.receivedToken,
    this.otherDeviceName,
  });

  @override
  Widget build(BuildContext context) {
    final displayToken = direction == TransferDirection.sent ? token : receivedToken;
    final title = direction == TransferDirection.sent ? 'Token Sent' : 'Token Received';
    final subtitle = direction == TransferDirection.sent
        ? 'Sent to $otherDeviceName'
        : 'Received from $otherDeviceName';

    return Scaffold(
      appBar: AppBar(title: const Text('Transfer Complete')),
      body: Padding(
        padding: const EdgeInsets.all(AppDimens.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 100, color: AppColors.success),
            const SizedBox(height: AppDimens.xl),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.success,
                  ),
            ),
            const SizedBox(height: AppDimens.md),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: AppDimens.xl),
            if (displayToken != null) _tokenCard(context, displayToken),
            const SizedBox(height: AppDimens.xl),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tokenCard(BuildContext context, Token token) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimens.lg),
      decoration: BoxDecoration(
        color: AppColors.fromHex(token.colorHex).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        border: Border.all(color: AppColors.fromHex(token.colorHex), width: 2),
      ),
      child: Column(
        children: [
          Text(token.type.emoji, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: AppDimens.md),
          Text(
            token.type.label,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: AppDimens.sm),
          Text(
            '\$${token.value.toStringAsFixed(2)} ${token.currency}',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.fromHex(token.colorHex),
                ),
          ),
        ],
      ),
    );
  }
}
