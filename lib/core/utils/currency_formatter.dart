import 'package:intl/intl.dart';

/// Formats monetary values with the correct symbol for the supported
/// currencies (USD, EUR, XAF).
class CurrencyFormatter {
  CurrencyFormatter._();

  static const Map<String, String> _symbols = <String, String>{
    'USD': '\$',
    'EUR': '€',
    'XAF': 'FCFA ',
  };

  /// Supported currency codes offered throughout the app.
  static const List<String> supported = <String>['USD', 'EUR', 'XAF'];

  /// Returns the symbol for [code], defaulting to the code itself.
  static String symbol(String code) => _symbols[code] ?? '$code ';

  /// Formats [value] with two decimals and the currency symbol,
  /// e.g. `$12.50` or `FCFA 5000.00`.
  static String format(double value, String code) {
    final formatter = NumberFormat.currency(
      symbol: symbol(code),
      decimalDigits: code == 'XAF' ? 0 : 2,
    );
    return formatter.format(value);
  }

  /// Same as [format] but prefixed with an explicit sign (`+`/`-`).
  static String signed(double value, String code, {required bool positive}) {
    final sign = positive ? '+' : '-';
    return '$sign${format(value.abs(), code)}';
  }
}
