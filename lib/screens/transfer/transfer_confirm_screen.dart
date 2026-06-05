import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../models/token_model.dart';
import '../../widgets/token_card.dart';
import 'transfer_token_screen.dart';

/// Review screen shown before an NFC transfer so the user must explicitly
/// confirm, preventing accidental sends. Includes an optional note field.
class TransferConfirmScreen extends StatefulWidget {
  final Token token;
  const TransferConfirmScreen({super.key, required this.token});

  @override
  State<TransferConfirmScreen> createState() => _TransferConfirmScreenState();
}

class _TransferConfirmScreenState extends State<TransferConfirmScreen> {
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final token = widget.token;
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Transfer')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.md),
        children: [
          Text('You are about to send',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppDimens.md),
          TokenCard(token: token),
          const SizedBox(height: AppDimens.sm),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              labelText: 'Add a note (optional)',
              prefixIcon: Icon(Icons.edit_note),
            ),
          ),
          const SizedBox(height: AppDimens.md),
          Container(
            padding: const EdgeInsets.all(AppDimens.md),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.accent),
                SizedBox(width: AppDimens.sm),
                Expanded(
                  child: Text(
                      'Keep both devices within 4 cm during the transfer. '
                      'It will cancel automatically if they move apart.'),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.md),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      foregroundColor: AppColors.error),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppDimens.sm),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success),
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => TransferTokenScreen(
                          token: token,
                          note: _noteCtrl.text.trim().isEmpty
                              ? null
                              : _noteCtrl.text.trim(),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.nfc),
                  label: const Text('Confirm & Send'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
