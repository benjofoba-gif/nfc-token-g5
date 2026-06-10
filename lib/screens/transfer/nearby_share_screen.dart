import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/services/nearby_share_service.dart';
import '../../models/token_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/profile_provider.dart';
import '../../providers/transfer_provider.dart';

/// Screen for phone-to-phone token transfer using Nearby Share
/// (Quick Share technology — BLE discovery + Wi-Fi Direct data transfer).
class NearbyShareScreen extends StatefulWidget {
  final Token? token; // null for receive mode
  const NearbyShareScreen({super.key, this.token});

  @override
  State<NearbyShareScreen> createState() => _NearbyShareScreenState();
}

class _NearbyShareScreenState extends State<NearbyShareScreen> {
  bool _started = false;
  Transaction? _resultTx;
  Token? _receivedToken;
  String? _senderName;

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
    final userName = profile.profile?.displayName ?? 'My Device';

    if (widget.token != null) {
      // Send mode
      _resultTx = await transfer.sendViaNearbyShare(
        widget.token!,
        senderName: userName,
      );
    } else {
      // Receive mode — also watch for received token in real-time
      final payloadSub = transfer.nearbyShare.receivedPayload.listen((data) {
        if (!mounted) return;
        final senderName = data['senderName'] as String? ?? 'Unknown';
        final tokenData = data['token'] as Map<String, dynamic>?;
        if (tokenData != null) {
          try {
            setState(() {
              _receivedToken = Token.fromJson(tokenData);
              _senderName = senderName;
            });
          } catch (_) {}
        }
      });

      _resultTx = await transfer.receiveViaNearbyShare(
        userName: userName,
      );

      await payloadSub.cancel();
    }

    if (!mounted) return;

    if (_resultTx != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => _NearbyShareResultScreen(
            direction: widget.token != null
                ? TransferDirection.sent
                : TransferDirection.received,
            token: widget.token ?? _receivedToken,
            transaction: _resultTx!,
          ),
        ),
      );
    } else {
      setState(() {}); // show error state
    }
  }

  @override
  void dispose() {
    context.read<TransferProvider>().stopNearbyShare();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transfer = context.watch<TransferProvider>();
    final nearbyState = transfer.nearbyShare.state;
    final errorMessage = transfer.nearbyShare.errorMessage;
    final endpoints = transfer.nearbyShare.discoveredEndpoints;
    final failed = nearbyState == NearbyShareState.error;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.token != null ? 'Send via Nearby' : 'Receive via Nearby'),
        actions: [
          if (nearbyState != NearbyShareState.idle &&
              nearbyState != NearbyShareState.success)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                transfer.stopNearbyShare();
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
            _buildPhaseContent(nearbyState, errorMessage, endpoints),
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
                        transfer.stopNearbyShare();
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
    NearbyShareState state,
    String? errorMessage,
    List<NearbyEndpoint> endpoints,
  ) {
    switch (state) {
      case NearbyShareState.idle:
        return const SizedBox.shrink();

      case NearbyShareState.advertising:
        return Column(
          children: [
            const SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(strokeWidth: 4),
            ),
            const SizedBox(height: AppDimens.md),
            Text(
              'Waiting for a receiver...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimens.sm),
            Text(
              'Make sure the other phone has the app open\nand taps "Receive via Nearby"',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        );

      case NearbyShareState.discovering:
        return Column(
          children: [
            const Icon(Icons.bluetooth_searching,
                size: 80, color: AppColors.accent),
            const SizedBox(height: AppDimens.md),
            Text(
              'Scanning for nearby devices...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimens.sm),
            if (endpoints.isNotEmpty)
              ...endpoints.map((e) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.phone_android),
                      title: Text(e.name),
                      subtitle: Text(e.id),
                    ),
                  ))
            else
              const Text(
                'Make sure the other phone has the app open\nand taps "Send via Nearby"',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
          ],
        );

      case NearbyShareState.connecting:
        return Column(
          children: [
            const Icon(Icons.bluetooth_connected,
                size: 80, color: AppColors.accent),
            const SizedBox(height: AppDimens.md),
            Text(
              'Connecting to device...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimens.sm),
            const LinearProgressIndicator(),
          ],
        );

      case NearbyShareState.connected:
        return Column(
          children: [
            const Icon(Icons.link, size: 80, color: AppColors.success),
            const SizedBox(height: AppDimens.md),
            Text(
              'Connected! Starting transfer...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        );

      case NearbyShareState.transferring:
        return Column(
          children: [
            const Icon(Icons.swap_horiz, size: 80, color: AppColors.success),
            const SizedBox(height: AppDimens.md),
            Text(
              widget.token != null ? 'Sending token...' : 'Receiving token...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimens.md),
            const LinearProgressIndicator(),
            if (_receivedToken != null) ...[
              const SizedBox(height: AppDimens.md),
              Container(
                padding: const EdgeInsets.all(AppDimens.md),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
                ),
                child: Column(
                  children: [
                    Text('${_receivedToken!.type.emoji} ${_receivedToken!.type.label}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
                    Text('from $_senderName',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ],
        );

      case NearbyShareState.success:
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

      case NearbyShareState.error:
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

/// Result screen shown after a Nearby Share transfer completes.
class _NearbyShareResultScreen extends StatelessWidget {
  final TransferDirection direction;
  final Token? token;
  final Transaction transaction;

  const _NearbyShareResultScreen({
    required this.direction,
    this.token,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final title = direction == TransferDirection.sent ? 'Token Sent!' : 'Token Received!';
    final subtitle = direction == TransferDirection.sent
        ? 'Sent to ${transaction.deviceName}'
        : 'Received from ${transaction.deviceName}';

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
            const SizedBox(height: AppDimens.sm),
            Text(
              'via Nearby Share',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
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
}
