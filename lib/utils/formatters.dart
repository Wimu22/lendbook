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

  /// How long ago something happened, for the Notifications list:
  /// "Just now", "5 min ago", "3 h ago", "2 days ago".
  /// After a week the normal date is clearer, e.g. "2026 December 20".
  static String timeAgo(DateTime time) {
    final Duration diff = DateTime.now().difference(time);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays == 1) return '1 day ago';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return date(time);
  }
}
