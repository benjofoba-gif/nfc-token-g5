import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/dimensions.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/token_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/chart_card.dart';
import '../../widgets/transaction_row.dart';

/// Visual overview of token activity: summary cards plus weekly, type and
/// method charts, and a top-contacts list. Powered by fl_chart.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  static const _typeColors = {
    TokenType.voucher: AppColors.primary,
    TokenType.loyalty: AppColors.accent,
    TokenType.discount: AppColors.warning,
    TokenType.bonus: AppColors.success,
  };

  @override
  Widget build(BuildContext context) {
    final analytics = context.watch<AnalyticsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: RefreshIndicator(
        onRefresh: () => context.read<AnalyticsProvider>().load(),
        child: ListView(
          padding: const EdgeInsets.all(AppDimens.md),
          children: [
            _summaryCards(analytics),
            const SizedBox(height: AppDimens.md),
            _weeklyChart(context, analytics),
            _typePie(context, analytics),
            _methodBreakdown(context, analytics),
            _topContacts(context),
          ],
        ),
      ),
    );
  }

  Widget _summaryCards(AnalyticsProvider a) {
    return SizedBox(
      height: 130,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          StatCard(
              icon: Icons.token,
              label: 'Tokens created',
              value: '${a.tokensCreated}',
              color: AppColors.primary),
          StatCard(
              icon: Icons.north_east,
              label: 'Value sent',
              value: a.totalSent.toStringAsFixed(2),
              color: AppColors.error),
          StatCard(
              icon: Icons.south_west,
              label: 'Value received',
              value: a.totalReceived.toStringAsFixed(2),
              color: AppColors.success),
          StatCard(
              icon: Icons.account_balance,
              label: 'Net balance',
              value: a.netBalance.toStringAsFixed(2),
              color: AppColors.accent),
        ],
      ),
    );
  }

  Widget _weeklyChart(BuildContext context, AnalyticsProvider a) {
    final data = a.weeklyActivity;
    final maxY = data
        .expand((d) => [d.received, d.sent])
        .fold<double>(1, (m, v) => v > m ? v : m);
    return ChartCard(
      title: 'Weekly Activity',
      subtitle: 'Value transferred per day (green received, red sent)',
      child: SizedBox(
        height: 200,
        child: BarChart(
          BarChartData(
            maxY: maxY * 1.2,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                  rod.toY.toStringAsFixed(2),
                  const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
            titlesData: FlTitlesData(
              leftTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, _) {
                    final i = value.toInt();
                    if (i < 0 || i >= data.length) return const SizedBox();
                    return Text(DateFormatter.weekday(data[i].day),
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 10));
                  },
                ),
              ),
            ),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barGroups: [
              for (var i = 0; i < data.length; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                      toY: data[i].received,
                      color: AppColors.success,
                      width: 7,
                      borderRadius: BorderRadius.circular(2)),
                  BarChartRodData(
                      toY: data[i].sent,
                      color: AppColors.error,
                      width: 7,
                      borderRadius: BorderRadius.circular(2)),
                ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typePie(BuildContext context, AnalyticsProvider a) {
    final dist = a.typeDistribution;
    final total = dist.values.fold<int>(0, (s, v) => s + v);
    if (total == 0) {
      return const ChartCard(
        title: 'Token Types',
        child: Text('No tokens created yet.',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return ChartCard(
      title: 'Token Types',
      subtitle: 'Distribution of created tokens',
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: dist.entries
                    .where((e) => e.value > 0)
                    .map((e) => PieChartSectionData(
                          value: e.value.toDouble(),
                          color: _typeColors[e.key],
                          title:
                              '${(e.value / total * 100).toStringAsFixed(0)}%',
                          radius: 50,
                          titleStyle: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ))
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: AppDimens.sm),
          Wrap(
            spacing: AppDimens.md,
            runSpacing: AppDimens.sm,
            children: dist.entries
                .map((e) => _legend(
                    _typeColors[e.key]!, '${e.key.label} (${e.value})'))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _methodBreakdown(BuildContext context, AnalyticsProvider a) {
    final methods = a.methodBreakdown;
    final maxCount =
        methods.values.fold<int>(1, (m, v) => v > m ? v : m).toDouble();
    return ChartCard(
      title: 'Transfer Methods',
      child: Column(
        children: methods.entries.map((e) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(TransactionRow.methodIcon(e.key),
                    size: 18, color: AppColors.textSecondary),
                const SizedBox(width: AppDimens.sm),
                SizedBox(width: 90, child: Text(e.key.label)),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                    child: LinearProgressIndicator(
                      value: e.value / maxCount,
                      minHeight: 10,
                      backgroundColor: AppColors.surfaceVariant,
                      valueColor: const AlwaysStoppedAnimation(
                          AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: AppDimens.sm),
                Text('${e.value}'),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _topContacts(BuildContext context) {
    final contacts = context.watch<ProfileProvider>().topContacts;
    return ChartCard(
      title: 'Top Contacts',
      child: contacts.isEmpty
          ? const Text('No contacts yet.',
              style: TextStyle(color: AppColors.textSecondary))
          : Column(
              children: contacts
                  .map((c) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                            child: Text(c.nickname.characters.first)),
                        title: Text(c.nickname),
                        subtitle: Text(
                            'Last seen ${DateFormatter.relative(c.lastSeen)}'),
                        trailing: Text('${c.transferCount}×',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700)),
                      ))
                  .toList(),
            ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
