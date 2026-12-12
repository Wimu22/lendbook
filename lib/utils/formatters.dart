import 'package:intl/intl.dart';

/// Turns numbers and dates into the text format used everywhere in the app
/// (PROJECT_PLAN.md section 7), so every screen shows them the same way.
class Formatters {
  // Created once and reused, instead of making a new formatter on every call.
  static final NumberFormat _moneyFormat = NumberFormat('#,##0.00', 'en_US');
  static final DateFormat _dateFormat = DateFormat('yyyy MMMM d', 'en_US');

  /// 5000 -> "Rs. 5,000.00"
  static String currency(double amount) {
    return 'Rs. ${_moneyFormat.format(amount)}';
  }

  /// DateTime(2026, 12, 20) -> "2026 December 20"
  static String date(DateTime date) {
    return _dateFormat.format(date);
  }
}
