import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/token_model.dart';
import '../models/transaction_model.dart';

/// Filter applied to the history list.
enum HistoryFilter { all, sent, received }

/// Holds transaction history with search + filter state.
class HistoryProvider extends ChangeNotifier {
  HistoryProvider({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  final DatabaseHelper _db;

  List<Transaction> _all = <Transaction>[];
  HistoryFilter _filter = HistoryFilter.all;
  String _query = '';

  /// The active filter.
  HistoryFilter get filter => _filter;

  /// The active search query.
  String get query => _query;

  /// All transactions (unfiltered).
  List<Transaction> get all => _all;

  /// Transactions after applying the current filter + search query.
  List<Transaction> get visible {
    Iterable<Transaction> list = _all;
    switch (_filter) {
      case HistoryFilter.sent:
        list = list.where((t) => t.direction == TransferDirection.sent);
        break;
      case HistoryFilter.received:
        list = list.where((t) => t.direction == TransferDirection.received);
        break;
      case HistoryFilter.all:
        break;
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      list = list.where((t) =>
          t.tokenType.label.toLowerCase().contains(q) ||
          t.deviceName.toLowerCase().contains(q) ||
          t.tokenValue.toStringAsFixed(2).contains(q));
    }
    return list.toList();
  }

  /// Sum of all received transaction values.
  double get totalReceived => _all
      .where((t) => t.direction == TransferDirection.received)
      .fold(0, (s, t) => s + t.tokenValue);

  /// Sum of all sent transaction values.
  double get totalSent => _all
      .where((t) => t.direction == TransferDirection.sent)
      .fold(0, (s, t) => s + t.tokenValue);

  /// Total transaction count.
  int get count => _all.length;

  /// Loads all transactions from the database.
  Future<void> load() async {
    _all = await _db.getAllTransactions();
    notifyListeners();
  }

  /// Sets the search query.
  void setQuery(String q) {
    _query = q;
    notifyListeners();
  }

  /// Sets the active filter.
  void setFilter(HistoryFilter f) {
    _filter = f;
    notifyListeners();
  }

  /// Adds (persists) a transaction and prepends it to the list.
  Future<void> addTransaction(Transaction tx) async {
    await _db.insertTransaction(tx);
    _all = [tx, ..._all];
    notifyListeners();
  }

  /// Deletes a transaction (used by swipe-to-delete and Undo).
  Future<void> deleteTransaction(String id) async {
    await _db.deleteTransaction(id);
    _all.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  /// Deletes every transaction (purge).
  Future<void> deleteAll() async {
    await _db.deleteAllTransactions();
    _all = <Transaction>[];
    notifyListeners();
  }
}
