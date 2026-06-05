import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/token_model.dart';
import '../../models/token_template_model.dart';
import '../../providers/token_provider.dart';
import '../../widgets/empty_state.dart';

/// Lets the user pick a saved template (returned via [Navigator.pop]) or seed a
/// few starter templates. Also supports deleting templates.
class TemplatePickerScreen extends StatelessWidget {
  const TemplatePickerScreen({super.key});

  static final List<TokenTemplate> _starters = [
    TokenTemplate(
        id: 'starter-coffee',
        name: 'Coffee Voucher',
        type: TokenType.voucher,
        value: 5,
        currency: 'USD',
        metadata: 'One free coffee',
        colorHex: '#F97316'),
    TokenTemplate(
        id: 'starter-loyalty',
        name: 'Loyalty 10pts',
        type: TokenType.loyalty,
        value: 10,
        currency: 'USD',
        colorHex: '#3B82F6'),
    TokenTemplate(
        id: 'starter-discount',
        name: '20% Discount',
        type: TokenType.discount,
        value: 20,
        currency: 'USD',
        colorHex: '#F59E0B'),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TokenProvider>();
    final saved = provider.templates;
    return Scaffold(
      appBar: AppBar(title: const Text('Token Templates')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.md),
        children: [
          Text('Starter templates',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppDimens.sm),
          ..._starters.map((t) => _tile(context, t, deletable: false)),
          const SizedBox(height: AppDimens.lg),
          Row(
            children: [
              Text('Saved templates',
                  style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _createTemplate(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New'),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.sm),
          if (saved.isEmpty)
            const EmptyState(
              icon: Icons.dashboard_customize_outlined,
              title: 'No saved templates',
              subtitle: 'Create one to reuse common token settings.',
            )
          else
            ...saved.map((t) => _tile(context, t, deletable: true)),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, TokenTemplate t,
      {required bool deletable}) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.fromHex(t.colorHex ?? '#7C3AED')
              .withValues(alpha: 0.3),
          child: Text(t.type.emoji),
        ),
        title: Text(t.name),
        subtitle: Text(
            '${t.type.label} · ${CurrencyFormatter.format(t.value, t.currency)}'),
        trailing: deletable
            ? IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error),
                onPressed: () =>
                    context.read<TokenProvider>().deleteTemplate(t.id),
              )
            : const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).pop(t),
      ),
    );
  }

  Future<void> _createTemplate(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final valueCtrl = TextEditingController();
    TokenType type = TokenType.voucher;
    final created = await showDialog<TokenTemplate>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('New Template'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: AppDimens.sm),
              TextField(
                controller: valueCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Value'),
              ),
              const SizedBox(height: AppDimens.sm),
              DropdownButton<TokenType>(
                value: type,
                isExpanded: true,
                items: TokenType.values
                    .map((t) => DropdownMenuItem(
                        value: t, child: Text('${t.emoji} ${t.label}')))
                    .toList(),
                onChanged: (v) => setLocal(() => type = v ?? type),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final value = double.tryParse(valueCtrl.text.trim());
                if (nameCtrl.text.trim().isEmpty || value == null) return;
                Navigator.pop(
                  ctx,
                  TokenTemplate(
                    id: const Uuid().v4(),
                    name: nameCtrl.text.trim(),
                    type: type,
                    value: value,
                    currency: 'USD',
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (created != null && context.mounted) {
      await context.read<TokenProvider>().saveTemplate(created);
    }
  }
}
