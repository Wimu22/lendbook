import 'package:cloud_firestore/cloud_firestore.dart';

/// One repayment of a loan, stored in Firestore at
/// loans/{loanId}/payments/{paymentId}.
/// The borrower adds it (confirmed = false) after paying outside the app;
/// the lender confirms it when they really received the money.
class Payment {
  // The Firestore document id (not saved inside the document).
  final String id;
  final double amount;
  final DateTime date; // the day the money was paid
  final bool confirmed; // true once the lender confirmed it
  final DateTime createdAt; // when it was added in the app

  Payment({
    required this.id,
    required this.amount,
    required this.date,
    this.confirmed = false,
    required this.createdAt,
  });

  /// Converts the payment into a Map so it can be saved in Firestore.
  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      // Firestore stores dates as Timestamp, not DateTime.
      'date': Timestamp.fromDate(date),
      'confirmed': confirmed,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Builds a payment from a Firestore document's id and data.
  factory Payment.fromMap(String id, Map<String, dynamic> map) {
    // Firestore can give back an int or a double, so read numbers as num.
    final Object? amount = map['amount'];
    final Object? date = map['date'];
    final Object? createdAt = map['createdAt'];

    return Payment(
      id: id,
      amount: amount is num ? amount.toDouble() : 0,
      date: date is Timestamp ? date.toDate() : DateTime.now(),
      confirmed: map['confirmed'] == true,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
    );
  }
}
