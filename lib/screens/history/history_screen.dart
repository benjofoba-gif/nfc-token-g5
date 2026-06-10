import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/services/export_service.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/token_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/history_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/transaction_row.dart';

/// Module 3 — searchable, filterable transaction history with export, swipe to
/// delete, detail sheets and a pinned summary strip.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Exporter',
            onPressed: () => _exportSheet(context, history),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppDimens.md),
            child: TextField(
              onChanged: history.setQuery,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.lightSurface,
                hintText: 'Rechercher type, valeur ou appareil',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          _filterTabs(context, history),
          const SizedBox(height: AppDimens.sm),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: AppDimens.md),
            padding: const EdgeInsets.all(AppDimens.md),
            decoration: BoxDecoration(
              color: AppColors.lightSurface,
              borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _summaryItem('Reçus',
                    '+${history.totalReceived.toStringAsFixed(2)}', AppColors.success),
                _summaryItem('Envoyés',
                    '-${history.totalSent.toStringAsFixed(2)}', AppColors.error),
                _summaryItem('Total', '${history.count}', AppColors.textPrimary),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.sm),
          Expanded(
            child: history.visible.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long,
                    title: 'Aucune transaction',
                    subtitle:
                        'Vos envois et réceptions s’afficheront ici.',
                  )
                : RefreshIndicator(
                    onRefresh: () => context.read<HistoryProvider>().load(),
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.md, vertical: AppDimens.sm),
                      itemCount: history.visible.length,
                      separatorBuilder: (context, index) => Divider(
                          height: AppDimens.md,
                          color: AppColors.border.withValues(alpha: 0.7)),
                      itemBuilder: (context, i) {
                        final tx = history.visible[i];
                        return Dismissible(
                          key: ValueKey(tx.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                            ),
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: AppDimens.lg),
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) => context
                              .read<HistoryProvider>()
                              .deleteTransaction(tx.id),
                          child: TransactionRow(
                            tx: tx,
                            onLongPress: () => _detailSheet(context, tx),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filterTabs(BuildContext context, HistoryProvider history) {
    final labels = {
      HistoryFilter.all: 'Tous',
      HistoryFilter.sent: 'Envoyés',
      HistoryFilter.received: 'Reçus',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.md),
      child: Row(
        children: labels.entries.map((e) {
          final active = history.filter == e.key;
          return Padding(
            padding: const EdgeInsets.only(right: AppDimens.sm),
            child: ChoiceChip(
              label: Text(e.value),
              selected: active,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                  color: active ? Colors.white : AppColors.textSecondary),
              onSelected: (_) =>
                  context.read<HistoryProvider>().setFilter(e.key),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12)),
      ],
    );
  }

  void _detailSheet(BuildContext context, Transaction tx) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(AppDimens.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Détails de la transaction',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: AppDimens.md),
            _row('Sens', tx.direction.label),
            _row('Type', '${tx.tokenType.emoji} ${tx.tokenType.label}'),
            _row('Montant', CurrencyFormatter.format(tx.tokenValue, tx.currency)),
            _row('Appareil', tx.deviceName),
            _row('Mode', tx.method.label),
            _row('Date', DateFormatter.dateTime(tx.timestamp)),
            if (tx.transferNote != null) _row('Note', tx.transferNote!),
            _row('Statut', tx.wasSuccessful ? 'Réussi' : 'Échoué'),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary)),
            Flexible(
                child: Text(value,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );

  void _exportSheet(BuildContext context, HistoryProvider history) {
    final export = ExportService();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Exporter en PDF'),
              onTap: () {
                Navigator.pop(context);
                export.exportPdf(history.all);
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart),
              title: const Text('Exporter en CSV'),
              onTap: () {
                Navigator.pop(context);
                export.exportCsv(history.all);
              },
            ),
          ],
        ),
      ),
    );
  }
}
