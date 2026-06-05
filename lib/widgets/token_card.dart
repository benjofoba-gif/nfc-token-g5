import 'package:flutter/material.dart';

import '../core/constants/colors.dart';
import '../core/constants/dimensions.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/date_formatter.dart';
import '../models/token_model.dart';

/// A reusable card representing a single [Token], with skin colour, status
/// badges (EXPIRED / USED) and optional action buttons.
class TokenCard extends StatelessWidget {
  final Token token;
  final VoidCallback? onTap;
  final VoidCallback? onTransfer;
  final VoidCallback? onShareQr;
  final VoidCallback? onDelete;

  const TokenCard({
    super.key,
    required this.token,
    this.onTap,
    this.onTransfer,
    this.onShareQr,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final skin = AppColors.fromHex(token.colorHex);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppDimens.md),
        padding: const EdgeInsets.all(AppDimens.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
          gradient: LinearGradient(
            colors: [skin.withValues(alpha: 0.85), skin.withValues(alpha: 0.45)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: skin.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(token.type.emoji,
                    style: const TextStyle(fontSize: 22)),
                const SizedBox(width: AppDimens.sm),
                Text(
                  token.type.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                ..._badges(),
              ],
            ),
            const SizedBox(height: AppDimens.md),
            Text(
              CurrencyFormatter.format(token.value, token.currency),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 28,
              ),
            ),
            if (token.metadata != null && token.metadata!.isNotEmpty) ...[
              const SizedBox(height: AppDimens.xs),
              Text(
                token.metadata!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
              ),
            ],
            const SizedBox(height: AppDimens.sm),
            Row(
              children: [
                Icon(Icons.schedule,
                    size: 14, color: Colors.white.withValues(alpha: 0.8)),
                const SizedBox(width: 4),
                Text(
                  token.expiresAt != null
                      ? 'Expires ${DateFormatter.date(token.expiresAt!)}'
                      : 'No expiry',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                ),
                const Spacer(),
                if (token.isOneTimeUse)
                  _chip('One-time', Colors.white.withValues(alpha: 0.25)),
              ],
            ),
            if (token.tags.isNotEmpty) ...[
              const SizedBox(height: AppDimens.sm),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: token.tags
                    .map((t) => _chip('#$t', Colors.white.withValues(alpha: 0.2)))
                    .toList(),
              ),
            ],
            if (_hasActions) ...[
              const SizedBox(height: AppDimens.md),
              Row(children: _actions()),
            ],
          ],
        ),
      ),
    );
  }

  bool get _hasActions =>
      onTransfer != null || onShareQr != null || onDelete != null;

  List<Widget> _actions() {
    final widgets = <Widget>[];
    if (onTransfer != null) {
      widgets.add(Expanded(
        child: _actionButton(Icons.nfc, 'Transfer', onTransfer!),
      ));
    }
    if (onShareQr != null) {
      if (widgets.isNotEmpty) widgets.add(const SizedBox(width: AppDimens.sm));
      widgets.add(Expanded(
        child: _actionButton(Icons.qr_code_2, 'Share as QR', onShareQr!),
      ));
    }
    if (onDelete != null) {
      if (widgets.isNotEmpty) widgets.add(const SizedBox(width: AppDimens.sm));
      widgets.add(_actionButton(Icons.delete_outline, null, onDelete!));
    }
    return widgets;
  }

  Widget _actionButton(IconData icon, String? label, VoidCallback onTap) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: label == null ? 12 : AppDimens.md, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: Colors.white),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(label,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _badges() {
    final badges = <Widget>[];
    if (token.isExpired) {
      badges.add(_chip('EXPIRED', AppColors.error));
    }
    if (token.isOneTimeUse && token.isUsed) {
      if (badges.isNotEmpty) badges.add(const SizedBox(width: 6));
      badges.add(_chip('USED', AppColors.textMuted));
    }
    return badges;
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
      ),
      child: Text(
        label,
        style: const TextStyle(
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}
