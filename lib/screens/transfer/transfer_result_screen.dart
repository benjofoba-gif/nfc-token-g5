import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/token_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/token_provider.dart';
import '../../providers/transfer_provider.dart';

/// Shows the outcome of a transfer with an animated check / X, a summary, and
/// (for sent transfers) a 5-second Undo SnackBar.
class TransferResultScreen extends StatefulWidget {
  final Transaction transaction;
  final TransferDirection direction;
  final bool success;
  final bool allowUndo;

  const TransferResultScreen({
    super.key,
    required this.transaction,
    required this.direction,
    this.success = true,
    this.allowUndo = false,
  });

  @override
  State<TransferResultScreen> createState() => _TransferResultScreenState();
}

class _TransferResultScreenState extends State<TransferResultScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.allowUndo && widget.success) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showUndo());
    }
  }

  void _showUndo() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        content: Text('Token sent to ${widget.transaction.deviceName}'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () async {
            final transfer = context.read<TransferProvider>();
            final ok = await transfer.undoLast();
            if (!mounted) return;
            if (ok) {
              final tokens = context.read<TokenProvider>();
              final history = context.read<HistoryProvider>();
              final analytics = context.read<AnalyticsProvider>();
              await tokens.load();
              await history.load();
              await analytics.load();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Transfer cancelled')),
              );
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.success ? AppColors.success : AppColors.error;
    final tx = widget.transaction;
    final received = widget.direction == TransferDirection.received;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 500),
                curve: Curves.elasticOut,
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.15),
                  ),
                  child: Icon(
                    widget.success
                        ? (received ? Icons.south_west : Icons.check)
                        : Icons.close,
                    size: 64,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: AppDimens.lg),
              Text(
                widget.success
                    ? (received ? 'Token Received!' : 'Token Sent!')
                    : 'Transfer Failed',
                style: Theme.of(context).textTheme.displayLarge,
              ),
              const SizedBox(height: AppDimens.xl),
              _summaryRow('Type', '${tx.tokenType.emoji} ${tx.tokenType.label}'),
              _summaryRow('Value',
                  CurrencyFormatter.format(tx.tokenValue, tx.currency)),
              _summaryRow('Device', tx.deviceName),
              _summaryRow('Method', tx.method.label),
              _summaryRow('Time', DateFormatter.dateTime(tx.timestamp)),
              const Spacer(),
              ElevatedButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
