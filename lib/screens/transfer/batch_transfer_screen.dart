import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/services/wifi_direct_service.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/token_model.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/token_provider.dart';
import '../../providers/transfer_provider.dart';
import '../../widgets/empty_state.dart';

/// Wi-Fi Direct batch transfer: multi-select tokens, pick a peer, then send all
/// with a live progress bar and a final summary.
class BatchTransferScreen extends StatefulWidget {
  const BatchTransferScreen({super.key});

  @override
  State<BatchTransferScreen> createState() => _BatchTransferScreenState();
}

class _BatchTransferScreenState extends State<BatchTransferScreen> {
  final Set<String> _selected = {};
  List<WifiPeer> _peers = [];
  bool _discovering = false;
  int _completed = 0;
  int _total = 0;
  bool _sending = false;

  Future<void> _discover() async {
    setState(() => _discovering = true);
    final peers =
        await context.read<TransferProvider>().wifiDirect.discoverPeers();
    if (mounted) {
      setState(() {
        _peers = peers;
        _discovering = false;
      });
    }
  }

  Future<void> _send(List<Token> tokens, WifiPeer peer) async {
    final transfer = context.read<TransferProvider>();
    final profile = context.read<ProfileProvider>();
    final selectedTokens =
        tokens.where((t) => _selected.contains(t.id)).toList();
    setState(() {
      _sending = true;
      _total = selectedTokens.length;
      _completed = 0;
    });
    final txs = await transfer.sendBatchViaWifi(
      selectedTokens,
      peer,
      senderName: profile.profile?.displayName ?? 'My Device',
      onProgress: (c, t) => setState(() {
        _completed = c;
        _total = t;
      }),
      notificationsEnabled: profile.profile?.notificationsEnabled ?? true,
    );
    // ignore: use_build_context_synchronously
    final tokenProvider = context.read<TokenProvider>();
    // ignore: use_build_context_synchronously
    final history = context.read<HistoryProvider>();
    // ignore: use_build_context_synchronously
    final analytics = context.read<AnalyticsProvider>();
    await tokenProvider.load();
    await history.load();
    await analytics.load();
    if (!mounted) return;
    setState(() => _sending = false);
    final totalValue = txs.fold<double>(0, (s, t) => s + t.tokenValue);
    final currency = txs.isNotEmpty ? txs.first.currency : 'USD';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batch Complete'),
        content: Text(
            '${txs.length} tokens sent · ${CurrencyFormatter.format(totalValue, currency)} total value'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickPeerAndSend(List<Token> tokens) async {
    if (_selected.isEmpty) return;
    if (_peers.isEmpty) await _discover();
    if (!mounted || _peers.isEmpty) return;
    final peer = await showModalBottomSheet<WifiPeer>(
      context: context,
      builder: (_) => ListView(
        shrinkWrap: true,
        children: _peers
            .map((p) => ListTile(
                  leading: const Icon(Icons.wifi_tethering),
                  title: Text(p.name),
                  subtitle: Text(p.address),
                  onTap: () => Navigator.pop(context, p),
                ))
            .toList(),
      ),
    );
    if (peer != null && mounted) await _send(tokens, peer);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.watch<TokenProvider>().transferableTokens;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch Transfer'),
        actions: [
          IconButton(
            icon: _discovering
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
            onPressed: _discovering ? null : _discover,
          ),
        ],
      ),
      body: tokens.isEmpty
          ? const EmptyState(
              icon: Icons.wifi_tethering,
              title: 'No tokens to send',
              subtitle: 'Create some tokens first.')
          : Column(
              children: [
                if (_sending)
                  Padding(
                    padding: const EdgeInsets.all(AppDimens.md),
                    child: Column(
                      children: [
                        LinearProgressIndicator(
                            value: _total == 0 ? 0 : _completed / _total),
                        const SizedBox(height: AppDimens.sm),
                        Text('Transferring $_completed / $_total'),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppDimens.md),
                    children: tokens
                        .map((t) => CheckboxListTile(
                              value: _selected.contains(t.id),
                              activeColor: AppColors.primary,
                              title: Text(
                                  '${t.type.emoji} ${t.type.label}'),
                              subtitle: Text(CurrencyFormatter.format(
                                  t.value, t.currency)),
                              onChanged: (v) => setState(() {
                                if (v == true) {
                                  _selected.add(t.id);
                                } else {
                                  _selected.remove(t.id);
                                }
                              }),
                            ))
                        .toList(),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: tokens.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppDimens.md),
                child: ElevatedButton.icon(
                  onPressed: _selected.isEmpty || _sending
                      ? null
                      : () => _pickPeerAndSend(tokens),
                  icon: const Icon(Icons.send),
                  label: Text('Send ${_selected.length} selected'),
                ),
              ),
            ),
    );
  }
}
