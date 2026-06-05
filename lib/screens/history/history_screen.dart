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
        title: const Text('History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Export',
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
              decoration: const InputDecoration(
                hintText: 'Search by type, value or device',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          _filterTabs(context, history),
          const SizedBox(height: AppDimens.sm),
          Expanded(
            child: history.visible.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long,
                    title: 'No transactions yet',
                    subtitle: 'Your sent and received tokens will appear here.')
                : RefreshIndicator(
                    onRefresh: () => context.read<HistoryProvider>().load(),
                    child: ListView.separated(
                      itemCount: history.visible.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final tx = history.visible[i];
                        return Dismissible(
                          key: ValueKey(tx.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: AppColors.error,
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
          _summaryStrip(context, history),
        ],
      ),
    );
  }

  Widget _filterTabs(BuildContext context, HistoryProvider history) {
    final labels = {
      HistoryFilter.all: 'All',
      HistoryFilter.sent: 'Sent',
      HistoryFilter.received: 'Received',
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

  Widget _summaryStrip(BuildContext context, HistoryProvider history) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.md),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _summaryItem('Received',
              '+${history.totalReceived.toStringAsFixed(2)}', AppColors.success),
          _summaryItem('Sent', '-${history.totalSent.toStringAsFixed(2)}',
              AppColors.error),
          _summaryItem('Count', '${history.count}', AppColors.textPrimary),
        ],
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
            Text('Transaction Details',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: AppDimens.md),
            _row('Direction', tx.direction.label),
            _row('Type', '${tx.tokenType.emoji} ${tx.tokenType.label}'),
            _row('Value', CurrencyFormatter.format(tx.tokenValue, tx.currency)),
            _row('Device', tx.deviceName),
            _row('Method', tx.method.label),
            _row('Time', DateFormatter.dateTime(tx.timestamp)),
            if (tx.transferNote != null) _row('Note', tx.transferNote!),
            _row('Status', tx.wasSuccessful ? 'Successful' : 'Failed'),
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
              title: const Text('Export as PDF'),
              onTap: () {
                Navigator.pop(context);
                export.exportPdf(history.all);
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart),
              title: const Text('Export as CSV'),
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
