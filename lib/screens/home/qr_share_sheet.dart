import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/token_model.dart';
import '../../providers/profile_provider.dart';
import '../../providers/transfer_provider.dart';

/// Shows a fullscreen bottom sheet with a QR code encoding [token]'s encrypted
/// payload plus Save / Share actions.
Future<void> showQrShareSheet(BuildContext context, Token token) {
  final transfer = context.read<TransferProvider>();
  final senderName =
      context.read<ProfileProvider>().profile?.displayName ?? 'My Device';
  final payload = transfer.qrPayload(token, senderName);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _QrSheet(token: token, payload: payload),
  );
}

class _QrSheet extends StatelessWidget {
  final Token token;
  final String payload;
  final GlobalKey _boundaryKey = GlobalKey();

  _QrSheet({required this.token, required this.payload});

  Future<File> _capture() async {
    final boundary = _boundaryKey.currentContext!.findRenderObject()
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/token_qr_${token.id}.png');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> _share() async {
    final file = await _capture();
    await Share.shareXFiles([XFile(file.path)],
        text: '${token.type.label} token from NFC Token App');
  }

  Future<void> _save(BuildContext context) async {
    final file = await _capture();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('QR image saved to ${file.path}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppDimens.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Share as QR', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: AppDimens.lg),
          RepaintBoundary(
            key: _boundaryKey,
            child: Container(
              padding: const EdgeInsets.all(AppDimens.md),
              color: Colors.white,
              child: QrImageView(
                data: payload,
                size: 240,
                backgroundColor: Colors.white,
                // High error correction for resilience.
                errorCorrectionLevel: QrErrorCorrectLevel.H,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.lg),
          Text('${token.type.emoji} ${token.type.label}',
              style: Theme.of(context).textTheme.titleLarge),
          Text(CurrencyFormatter.format(token.value, token.currency),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: AppColors.primaryLight)),
          if (token.expiresAt != null)
            Text('Expires ${DateFormatter.date(token.expiresAt!)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary)),
          const SizedBox(height: AppDimens.md),
          const Text(
            'QR transfers are less secure than NFC. Use NFC when possible.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.warning, fontSize: 12),
          ),
          const SizedBox(height: AppDimens.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _save(context),
                  icon: const Icon(Icons.download),
                  label: const Text('Save Image'),
                ),
              ),
              const SizedBox(width: AppDimens.sm),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _share,
                  icon: const Icon(Icons.share),
                  label: const Text('Share QR'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
