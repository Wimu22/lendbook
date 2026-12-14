import 'package:cloud_firestore/cloud_firestore.dart';

/// One loan between a borrower and a lender, stored in Firestore at
/// loans/{loanId}. The app only keeps a record; no real money moves.
class Loan {
  // The allowed values for [status]. Using constants avoids typos
  // like 'Accepted' or 'acepted' in other files.
  static const String pending = 'pending';
  static const String accepted = 'accepted';
  static const String rejected = 'rejected';
  static const String paid = 'paid';

  // The Firestore document id. It is NOT saved inside the document,
  // because Firestore already keeps it as the document's name.
  final String id;
  final String borrowerId;
  final String borrowerUsername;
  final String lenderId;
  final String lenderUsername;
  final double amount;
  final double paidAmount; // sum of the payments the lender confirmed
  final DateTime dueDate;
  final String note;
  final String status; // one of pending, accepted, rejected, paid
  final DateTime createdAt;

  Loan({
    required this.id,
    required this.borrowerId,
    required this.borrowerUsername,
    required this.lenderId,
    required this.lenderUsername,
    required this.amount,
    this.paidAmount = 0,
    required this.dueDate,
    this.note = '',
    this.status = pending,
    required this.createdAt,
  });

  /// Both users of the loan. Saved in Firestore so we can find
  /// "all my loans" with one array-contains query, and so the security
  /// rules can check that the reader is one of the two users.
  List<String> get participants => [borrowerId, lenderId];

  /// How much is still owed.
  double get remainingAmount => amount - paidAmount;

  /// Converts the loan into a Map so it can be saved in Firestore.
  Map<String, dynamic> toMap() {
    return {
      'borrowerId': borrowerId,
      'borrowerUsername': borrowerUsername,
      'lenderId': lenderId,
      'lenderUsername': lenderUsername,
      'participants': participants,
      'amount': amount,
      'paidAmount': paidAmount,
      // Firestore stores dates as Timestamp, not DateTime.
      'dueDate': Timestamp.fromDate(dueDate),
      'note': note,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Builds a loan from a Firestore document's id and data.
  factory Loan.fromMap(String id, Map<String, dynamic> map) {
    // Firestore can give back an int (e.g. 5000) or a double (e.g. 5000.5),
    // so read numbers as num first.
    final Object? amount = map['amount'];
    final Object? paidAmount = map['paidAmount'];
    final Object? dueDate = map['dueDate'];
    final Object? createdAt = map['createdAt'];

    // An unknown status (a badly saved document) is treated as pending,
    // so the rest of the app only ever sees the four known values.
    final Object? status = map['status'];
    final List<String> knownStatuses = [pending, accepted, rejected, paid];

    return Loan(
      id: id,
      borrowerId: map['borrowerId'] ?? '',
      borrowerUsername: map['borrowerUsername'] ?? '',
      lenderId: map['lenderId'] ?? '',
      lenderUsername: map['lenderUsername'] ?? '',
      amount: amount is num ? amount.toDouble() : 0,
      paidAmount: paidAmount is num ? paidAmount.toDouble() : 0,
      dueDate: dueDate is Timestamp ? dueDate.toDate() : DateTime.now(),
      note: map['note'] ?? '',
      status: knownStatuses.contains(status) ? status as String : pending,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
    );
  }
}
