import 'package:flutter/material.dart';

import '../core/constants/colors.dart';
import '../core/constants/dimensions.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/date_formatter.dart';
import '../models/token_model.dart';
import '../models/transaction_model.dart';

/// A single row in the history list representing one [Transaction].
class TransactionRow extends StatelessWidget {
  final Transaction tx;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const TransactionRow({
    super.key,
    required this.tx,
    this.onTap,
    this.onLongPress,
  });

  /// Icon representing the transport used.
  static IconData methodIcon(TransferMethod method) {
    switch (method) {
      case TransferMethod.nfc:
        return Icons.nfc;
      case TransferMethod.bluetooth:
        return Icons.bluetooth;
      case TransferMethod.wifiDirect:
        return Icons.wifi_tethering;
      case TransferMethod.nearbyShare:
        return Icons.share;
      case TransferMethod.qrCode:
        return Icons.qr_code_2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final received = tx.direction == TransferDirection.received;
    final color = received ? AppColors.success : AppColors.error;
    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: AppDimens.md, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(
          received ? Icons.south_west : Icons.north_east,
          color: color,
        ),
      ),
      title: Text(
        '${tx.direction.label} · ${tx.tokenType.label}',
        style: Theme.of(context)
            .textTheme
            .bodyLarge
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${tx.deviceName} · ${DateFormatter.relative(tx.timestamp)}',
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(color: AppColors.textSecondary),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            CurrencyFormatter.signed(tx.tokenValue, tx.currency,
                positive: received),
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Icon(methodIcon(tx.method),
              size: 14, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
