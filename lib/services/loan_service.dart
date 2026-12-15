import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/loan.dart';
import '../models/user_model.dart';
import 'loan_exception.dart';

/// Talks to the Firestore "loans" collection, and to "users" to find a
/// lender by username.
///
/// Every method throws a [LoanException] with a friendly message when
/// something goes wrong.
class LoanService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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
          .get();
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

      final DocumentReference<Map<String, dynamic>> doc = await _loans.add(
        loan.toMap(),
      );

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
          .get();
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
      await _loans.doc(loanId).update({'status': newStatus});
    } catch (e) {
      throw _toLoanException(e, 'Could not update the loan. Please try again.');
    }
  }

  /// Deletes a loan (used when the borrower cancels a pending request).
  Future<void> deleteLoan(String loanId) async {
    try {
      await _loans.doc(loanId).delete();
    } catch (e) {
      throw _toLoanException(
        e,
        'Could not cancel the request. Please try again.',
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
