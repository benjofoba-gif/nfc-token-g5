import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/token_model.dart';
import '../models/transaction_model.dart';

/// One day's worth of aggregated transfer values for the weekly bar chart.
class DailyActivity {
  final DateTime day;
  final double received;
  final double sent;
  const DailyActivity(
      {required this.day, required this.received, required this.sent});
}

/// Aggregates tokens + transactions into the numbers and series consumed by the
/// analytics dashboard charts.
class AnalyticsProvider extends ChangeNotifier {
  AnalyticsProvider({DatabaseHelper? db})
      : _db = db ?? DatabaseHelper.instance;

  final DatabaseHelper _db;

  List<Token> _tokens = <Token>[];
  List<Transaction> _transactions = <Transaction>[];

  /// Total tokens created.
  int get tokensCreated => _tokens.length;

  /// Sum of sent transaction values.
  double get totalSent => _transactions
      .where((t) => t.direction == TransferDirection.sent)
      .fold(0, (s, t) => s + t.tokenValue);

  /// Sum of received transaction values.
  double get totalReceived => _transactions
      .where((t) => t.direction == TransferDirection.received)
      .fold(0, (s, t) => s + t.tokenValue);

  /// Net balance (received − sent).
  double get netBalance => totalReceived - totalSent;

  /// Loads source data and recomputes aggregates.
  Future<void> load() async {
    _tokens = await _db.getAllTokens();
    _transactions = await _db.getAllTransactions();
    notifyListeners();
  }

  /// Returns the last 7 days of activity (oldest → newest) for the bar chart.
  List<DailyActivity> get weeklyActivity {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List<DailyActivity>.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      final dayTx = _transactions.where((t) {
        final d = DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
        return d == day;
      });
      final received = dayTx
          .where((t) => t.direction == TransferDirection.received)
          .fold<double>(0, (s, t) => s + t.tokenValue);
      final sent = dayTx
          .where((t) => t.direction == TransferDirection.sent)
          .fold<double>(0, (s, t) => s + t.tokenValue);
      return DailyActivity(day: day, received: received, sent: sent);
    });
  }

  /// Count of created tokens per [TokenType] for the pie chart.
  Map<TokenType, int> get typeDistribution {
    final map = <TokenType, int>{for (final t in TokenType.values) t: 0};
    for (final token in _tokens) {
      map[token.type] = (map[token.type] ?? 0) + 1;
    }
    return map;
  }

  /// Count of transfers per [TransferMethod] for the method breakdown chart.
  Map<TransferMethod, int> get methodBreakdown {
    final map = <TransferMethod, int>{
      for (final m in TransferMethod.values) m: 0
    };
    for (final tx in _transactions) {
      map[tx.method] = (map[tx.method] ?? 0) + 1;
    }
    return map;
  }
}
