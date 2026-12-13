/// One income or expense line in the offline cash book.
/// Saved in the Hive box "cash_entries" as a Map (no code generation).
class CashEntry {
  // The two allowed values for [type]. Using constants avoids typos
  // like 'Income' or 'expence' in other files.
  static const String income = 'income';
  static const String expense = 'expense';

  final String id;
  // Owner of the entry. Two people can log in on the same phone, so every
  // entry remembers whose it is and each user only sees their own.
  final String userId;
  final String title;
  final double amount; // always positive; [type] says if it is in or out
  final String type; // CashEntry.income or CashEntry.expense
  final DateTime date;
  final String note;

  CashEntry({
    required this.id,
    required this.userId,
    required this.title,
    required this.amount,
    required this.type,
    required this.date,
    this.note = '',
  });

  bool get isIncome => type == income;

  /// Converts the entry into a Map so Hive can save it.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'amount': amount,
      'type': type,
      // Saved as a number so it is easy to read back and sort.
      'date': date.millisecondsSinceEpoch,
      'note': note,
    };
  }

  /// Builds an entry from a Map read from Hive.
  factory CashEntry.fromMap(Map<String, dynamic> map) {
    // Hive may give back an int or a double, so read it as num first.
    final Object? amount = map['amount'];
    final Object? date = map['date'];

    return CashEntry(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      amount: amount is num ? amount.toDouble() : 0,
      // Anything that is not 'income' is treated as an expense.
      type: map['type'] == income ? income : expense,
      date: date is int
          ? DateTime.fromMillisecondsSinceEpoch(date)
          : DateTime.now(),
      note: map['note'] ?? '',
    );
  }
}
