import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/loan.dart';
import '../models/payment.dart';
import '../models/user_model.dart';
import '../utils/network_constants.dart';
import 'loan_exception.dart';

/// Talks to the Firestore "loans" collection (and each loan's "payments"
/// sub-collection), and to "users" to find a lender by username.
///
/// Every method throws a [LoanException] with a friendly message when
/// something goes wrong.
class LoanService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Normally, when there is no internet, Firestore quietly answers from the
  // copy saved on the phone. That is fine for showing lists, but not for
  // checks before a save: those need the real data. With this option the
  // read fails with "unavailable" instead of using the phone's copy.
  static const GetOptions _serverOnly = GetOptions(source: Source.server);

  /// Shortcuts to the two collections we use.
  CollectionReference<Map<String, dynamic>> get _loans =>
      _firestore.collection('loans');
  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  /// Finds the user with exactly this username. Returns null if nobody has it.
  /// Usernames are saved in lowercase, so the search text is made lowercase
  /// too ("Kamal" finds "kamal").
  Future<UserModel?> findUserByUsername(String username) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> result = await _users
          .where('username', isEqualTo: username.trim().toLowerCase())
          .limit(1)
          // Offline, the phone's copy would wrongly say "user not found".
          .get(_serverOnly);
      if (result.docs.isEmpty) {
        return null;
      }
      return UserModel.fromMap(result.docs.first.data());
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not search for the user. Please try again.',
      );
    }
  }

  /// Saves a new loan request from [borrower] to [lender] with status pending.
  /// Returns the saved loan, including the id Firestore gave it.
  Future<Loan> createLoanRequest({
    required UserModel borrower,
    required UserModel lender,
    required double amount,
    required DateTime dueDate,
    String note = '',
  }) async {
    try {
      // Safety check: a loan to yourself makes no sense. The form also
      // checks this, but the service should never save a bad loan.
      if (borrower.uid == lender.uid) {
        throw LoanException('You cannot send a loan request to yourself.');
      }

      final Loan loan = Loan(
        id: '', // not known yet: Firestore creates it in add() below
        borrowerId: borrower.uid,
        borrowerUsername: borrower.username,
        lenderId: lender.uid,
        lenderUsername: lender.username,
        amount: amount,
        paidAmount: 0,
        dueDate: dueDate,
        note: note.trim(),
        status: Loan.pending,
        createdAt: DateTime.now(),
      );

      final DocumentReference<Map<String, dynamic>> doc = await _loans
          .add(loan.toMap())
          .timeout(NetworkConstants.saveTimeout);

      // Return the same loan, now with its real id.
      return Loan.fromMap(doc.id, loan.toMap());
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not send the loan request. Please try again.',
      );
    }
  }

  /// Returns every loan where [uid] is the borrower or the lender, newest first.
  Future<List<Loan>> getMyLoans(String uid) async {
    try {
      // No orderBy here: array-contains + orderBy would need a composite
      // index in Firestore. Sorting a few loans in Dart is just as easy.
      final QuerySnapshot<Map<String, dynamic>> result = await _loans
          .where('participants', arrayContains: uid)
          .get();
      _checkNotMissing(result);

      final List<Loan> loans = [];
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in result.docs) {
        loans.add(Loan.fromMap(doc.id, doc.data()));
      }
      loans.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return loans;
    } catch (e) {
      throw _toLoanException(e, 'Could not load your loans. Please try again.');
    }
  }

  /// Reads one loan again from Firestore, to get its latest status.
  /// Returns null if the loan no longer exists (e.g. it was cancelled).
  Future<Loan?> getLoan(String loanId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _loans
          .doc(loanId)
          .get(_serverOnly);
      final Map<String, dynamic>? data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }
      return Loan.fromMap(doc.id, data);
    } catch (e) {
      throw _toLoanException(e, 'Could not load the loan. Please try again.');
    }
  }

  /// Changes only the status of a loan, e.g. pending -> accepted.
  /// Only "status" is sent, because the security rules do not allow
  /// changing the other fields.
  Future<void> updateStatus(String loanId, String newStatus) async {
    try {
      await _loans
          .doc(loanId)
          .update({'status': newStatus})
          .timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toLoanException(e, 'Could not update the loan. Please try again.');
    }
  }

  /// Deletes a loan (used when the borrower cancels a pending request).
  Future<void> deleteLoan(String loanId) async {
    try {
      await _loans.doc(loanId).delete().timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not cancel the request. Please try again.',
      );
    }
  }

  // ---------- Payments: loans/{loanId}/payments ----------

  /// Shortcut to one loan's payments sub-collection.
  CollectionReference<Map<String, dynamic>> _payments(String loanId) =>
      _loans.doc(loanId).collection('payments');

  /// Returns all payments of a loan, newest first.
  Future<List<Payment>> getPayments(String loanId) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> result = await _payments(loanId)
          .get();
      _checkNotMissing(result);

      final List<Payment> payments = [];
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in result.docs) {
        payments.add(Payment.fromMap(doc.id, doc.data()));
      }
      // Newest payment date first; same day -> the one added last first.
      payments.sort((a, b) {
        final int byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
      });
      return payments;
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not load the payments. Please try again.',
      );
    }
  }

  /// Reads one payment again, to get its latest "confirmed" value.
  /// Returns null if it no longer exists (e.g. the borrower deleted it).
  Future<Payment?> getPayment(String loanId, String paymentId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _payments(loanId)
          .doc(paymentId)
          .get(_serverOnly);
      final Map<String, dynamic>? data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }
      return Payment.fromMap(doc.id, data);
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not load the payment. Please try again.',
      );
    }
  }

  /// Saves a new, not yet confirmed payment for a loan.
  Future<void> addPayment(String loanId, double amount, DateTime date) async {
    try {
      final Payment payment = Payment(
        id: '', // Firestore creates the id in add()
        amount: amount,
        date: date,
        confirmed: false,
        createdAt: DateTime.now(),
      );
      await _payments(loanId)
          .add(payment.toMap())
          .timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not save the payment. Please try again.',
      );
    }
  }

  /// Deletes a payment (the borrower removes one that is not confirmed).
  Future<void> deletePayment(String loanId, String paymentId) async {
    try {
      await _payments(loanId)
          .doc(paymentId)
          .delete()
          .timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not delete the payment. Please try again.',
      );
    }
  }

  /// The lender confirms a payment: marks it confirmed AND adds its amount
  /// to the loan's paidAmount.
  Future<void> confirmPayment(String loanId, Payment payment) async {
    try {
      // A batch saves both changes together: either both happen or
      // neither does. So paidAmount can never get out of step with the
      // confirmed payments (e.g. if the internet drops halfway).
      final WriteBatch batch = _firestore.batch();
      batch.update(_payments(loanId).doc(payment.id), {'confirmed': true});
      // FieldValue.increment asks Firestore to add to the saved value
      // itself, instead of us sending "old value + amount". If our copy of
      // paidAmount is out of date, the result is still correct.
      batch.update(_loans.doc(loanId), {
        'paidAmount': FieldValue.increment(payment.amount),
      });
      await batch.commit().timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not confirm the payment. Please try again.',
      );
    }
  }

  /// Offline, a list that was never loaded on this phone comes back EMPTY
  /// instead of failing. Then we must say "no internet", not "no loans".
  void _checkNotMissing(QuerySnapshot<Map<String, dynamic>> result) {
    if (result.docs.isEmpty && result.metadata.isFromCache) {
      throw LoanException(
        'No internet connection. Please check your connection and try again.',
      );
    }
  }

  /// Turns any error into a [LoanException] with a message a user understands.
  /// [fallback] is used when the error is not one we know.
  LoanException _toLoanException(Object error, String fallback) {
    // Already friendly (thrown by our own code above).
    if (error is LoanException) {
      return error;
    }

    if (error is TimeoutException) {
      return LoanException(NetworkConstants.slowSaveMessage);
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'unavailable':
          return LoanException(
            'No internet connection. Please check your connection and try again.',
          );
        case 'permission-denied':
          return LoanException('You do not have permission to do this.');
        case 'not-found':
          // e.g. the borrower cancelled the request while the lender was
          // looking at it.
          return LoanException('This loan no longer exists.');
      }
    }

    return LoanException(fallback);
  }
}
