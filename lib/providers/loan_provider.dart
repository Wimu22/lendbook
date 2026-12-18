import 'package:flutter/foundation.dart';

import '../models/loan.dart';
import '../models/notification_model.dart';
import '../models/payment.dart';
import '../models/user_model.dart';
import '../services/connectivity_service.dart';
import '../services/loan_exception.dart';
import '../services/loan_service.dart';
import '../services/notification_exception.dart';
import '../services/notification_service.dart';
import '../services/reminder_service.dart';
import '../utils/formatters.dart';

/// Holds the logged-in user's loans (both lent and borrowed) and the
/// loading / error state for the loan screens.
/// Screens call these methods; this class calls LoanService and then
/// notifyListeners() so the screens rebuild.
class LoanProvider extends ChangeNotifier {
  final LoanService _loanService = LoanService();
  final NotificationService _notificationService = NotificationService();
  final ReminderService _reminderService = ReminderService();
  final ConnectivityService _connectivityService = ConnectivityService();

  // The logged-in user, or null when nobody is logged in.
  // Set by setUser(), which main.dart calls whenever AuthProvider changes.
  // We keep the whole UserModel (not only the uid) because a new loan
  // request also saves the borrower's username.
  UserModel? _user;
  List<Loan> _loans = [];
  bool _isLoading = false;
  bool _isBusy = false;
  String? _errorMessage;
  String? _loadErrorMessage;

  // Payments of the loan that is open on the Loan Detail screen.
  // [_paymentsLoanId] says which loan they belong to.
  List<Payment> _payments = [];
  String? _paymentsLoanId;
  bool _isLoadingPayments = false;
  String? _paymentsErrorMessage;

  /// All my loans, newest first (LoanService sorts them).
  List<Loan> get loans => _loans;

  /// Loans where I am the lender (other people owe me).
  List<Loan> get loansILent {
    return _loans.where((Loan loan) => loan.lenderId == _user?.uid).toList();
  }

  /// Loans where I am the borrower (I owe other people).
  List<Loan> get loansIBorrowed {
    return _loans.where((Loan loan) => loan.borrowerId == _user?.uid).toList();
  }

  /// True while the loan list is being loaded (show a loading indicator).
  bool get isLoading => _isLoading;

  /// True while searching for a user, sending a request, answering /
  /// cancelling a loan, or adding / confirming / deleting a payment
  /// (disable the buttons so the user can't tap twice).
  bool get isBusy => _isBusy;

  /// The last friendly error message from an action (search, request,
  /// accept / reject / cancel, payments), or null if the last action worked.
  String? get errorMessage => _errorMessage;

  /// Why the loan list could not be loaded, or null if it loaded fine.
  /// Kept apart from [errorMessage], so a failed user search on the New
  /// Loan Request screen does not show up as an error on the Loans list.
  String? get loadErrorMessage => _loadErrorMessage;

  /// Finds a loan in my list by its id, or null if it is not there
  /// (e.g. it was cancelled). The Loan Detail screen uses this so it always
  /// shows the newest copy of the loan.
  Loan? loanById(String loanId) {
    for (final Loan loan in _loans) {
      if (loan.id == loanId) return loan;
    }
    return null;
  }

  /// True if I am the lender of [loan], false if I am the borrower.
  bool isLender(Loan loan) => loan.lenderId == _user?.uid;

  // ---------- Dashboard ----------

  /// Dashboard "I owe": what is still left to pay on loans I borrowed.
  /// Only accepted loans count: pending and rejected ones were never
  /// agreed, and paid ones are finished.
  double get totalIOwe => _totalRemaining(loansIBorrowed);

  /// Dashboard "Owed to me": what people still owe me on loans I lent.
  double get totalOwedToMe => _totalRemaining(loansILent);

  /// Dashboard "Upcoming due": my next 3 accepted loans, earliest due date
  /// first (overdue ones come first, because their date is the earliest).
  List<Loan> get upcomingDueLoans {
    final List<Loan> accepted = _loans
        .where((Loan loan) => loan.status == Loan.accepted)
        .toList();
    accepted.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return accepted.take(3).toList();
  }

  /// Sum of the remaining amounts of the accepted loans in [loans].
  double _totalRemaining(List<Loan> loans) {
    double total = 0;
    for (final Loan loan in loans) {
      if (loan.status == Loan.accepted) total += loan.remainingAmount;
    }
    return total;
  }

  /// The payments of [loanId], newest first. Empty if they are not loaded
  /// (so a different loan's payments are never shown by mistake).
  List<Payment> paymentsFor(String loanId) {
    return _paymentsLoanId == loanId ? _payments : [];
  }

  /// True while the payments of the open loan are being loaded.
  bool get isLoadingPayments => _isLoadingPayments;

  /// Why the payments could not be loaded, or null if they loaded fine.
  String? get paymentsErrorMessage => _paymentsErrorMessage;

  /// Total of the payments the lender has NOT confirmed yet.
  double unconfirmedTotal(String loanId) {
    return _sumUnconfirmed(paymentsFor(loanId));
  }

  /// How much the borrower can still add as new payments:
  /// amount - paidAmount (confirmed) - payments waiting for confirmation.
  double amountLeftToAdd(Loan loan) {
    return _leftToAdd(loan, paymentsFor(loan.id));
  }

  /// True when I (the lender) may mark [loan] as paid (section 6):
  /// it is accepted, nothing is left to pay, and every payment is confirmed.
  /// The payments must be loaded, otherwise we can't know they are all
  /// confirmed.
  bool canMarkAsPaid(Loan loan) {
    final bool paymentsLoaded =
        _paymentsLoanId == loan.id &&
        !_isLoadingPayments &&
        _paymentsErrorMessage == null;
    return isLender(loan) &&
        loan.status == Loan.accepted &&
        paymentsLoaded &&
        _isPaidInFull(loan, paymentsFor(loan.id));
  }

  /// Called by main.dart every time the login changes.
  /// When a different user logs in (or someone logs out), the old user's
  /// loans are thrown away so nobody sees another person's loans.
  void setUser(UserModel? user) {
    if (user?.uid == _user?.uid) return; // same user: nothing to do
    _user = user;
    _loans = [];
    _isLoading = false;
    _isBusy = false;
    _errorMessage = null;
    _loadErrorMessage = null;
    _payments = [];
    _paymentsLoanId = null;
    _isLoadingPayments = false;
    _paymentsErrorMessage = null;
    // No notifyListeners() and no loading here: this runs while Flutter is
    // building, and notifying during a build causes an error. The Loans
    // screen calls loadMyLoans() when it opens.
  }

  /// Loads all my loans from Firestore, e.g. when the Loans screen opens
  /// or the user pulls to refresh.
  Future<void> loadMyLoans() async {
    final UserModel? user = _user;
    if (user == null) return;

    _isLoading = true;
    _loadErrorMessage = null;
    notifyListeners();

    bool loadedOk = false;
    try {
      final List<Loan> loaded = await _loanService.getMyLoans(user.uid);
      // While we were waiting for Firestore, the user might have logged
      // out or switched account. Then these loans are not theirs: ignore.
      if (_user?.uid != user.uid) return;
      _loans = loaded;
      loadedOk = true;
    } on LoanException catch (e) {
      _loadErrorMessage = e.message;
    } catch (e) {
      _loadErrorMessage = 'Something went wrong. Please try again.';
    }

    _isLoading = false;
    notifyListeners();

    // Only with fresh data: with an old list we might schedule reminders
    // for a loan that was paid in the meantime.
    if (loadedOk) {
      await _updateReminders(user.uid);
    }
  }

  /// Keeps the local reminders on this phone in step with my loans
  /// (section 6). Only loans I BORROWED get reminders: the lender accepts
  /// on their own phone, so the borrower's phone schedules them here.
  /// - accepted and money still owed: replace its 3 reminders
  /// - anything else (paid, or nothing left to pay): cancel its reminders
  Future<void> _updateReminders(String uid) async {
    for (final Loan loan in _loans) {
      if (loan.borrowerId != uid) continue;
      try {
        if (loan.status == Loan.accepted &&
            _roundMoney(loan.remainingAmount) > 0) {
          await _reminderService.scheduleLoanReminders(loan);
        } else {
          await _reminderService.cancelLoanReminders(loan.id);
        }
      } catch (e) {
        // A reminder problem must not break the loans screens, so only log
        // it and carry on with the next loan.
        debugPrint('Could not update reminders for loan ${loan.id}: $e');
      }
    }
  }

  /// Looks up a lender by username. Returns the user if found; if not,
  /// returns null and the reason is in [errorMessage].
  Future<UserModel?> searchUser(String username) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return null;
    }

    final String cleanUsername = username.trim().toLowerCase();
    if (cleanUsername.isEmpty) {
      _errorMessage = 'Please enter a username.';
      notifyListeners();
      return null;
    }
    // Checked before searching, so we don't waste a Firestore read.
    if (cleanUsername == me.username) {
      _errorMessage = 'You cannot send a loan request to yourself.';
      notifyListeners();
      return null;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    UserModel? found;
    try {
      await _requireInternet('search for a user');
      found = await _loanService.findUserByUsername(cleanUsername);
      if (found == null) {
        _errorMessage = 'User not found. Check the username and try again.';
      }
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    _isBusy = false;
    notifyListeners();
    return found;
  }

  /// Sends a loan request from me (the borrower) to [lender].
  /// Returns true if it worked; if not, the reason is in [errorMessage].
  Future<bool> createLoanRequest({
    required UserModel lender,
    required double amount,
    required DateTime dueDate,
    String note = '',
  }) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet('send a loan request');
      final Loan loan = await _loanService.createLoanRequest(
        borrower: me,
        lender: lender,
        amount: amount,
        dueDate: dueDate,
        note: note,
      );
      // Put the new loan at the top of the list (newest first), so the
      // Loans screen shows it at once without reading Firestore again.
      if (_user?.uid == me.uid) {
        _loans = [loan, ..._loans];
      }
      success = true;
      await _notifyOtherUser(
        me: me,
        toUserId: lender.uid,
        loanId: loan.id,
        type: NotificationModel.request,
        message: '${me.username} requested ${Formatters.currency(amount)}',
      );
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    _isBusy = false;
    notifyListeners();
    return success;
  }

  /// The lender answers a pending request: [newStatus] is Loan.accepted or
  /// Loan.rejected. Returns true if it worked; if not, the reason is in
  /// [errorMessage]. (Marking as paid is a different rule and comes later.)
  Future<bool> updateStatus(Loan loan, String newStatus) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }
    // Section 6: only the lender can accept or reject. The security rules
    // let both users change the status, so the app must check this itself.
    if (loan.lenderId != me.uid) {
      _errorMessage = 'Only the lender can accept or reject this request.';
      notifyListeners();
      return false;
    }
    if (newStatus != Loan.accepted && newStatus != Loan.rejected) {
      _errorMessage = 'This action is not allowed.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet('answer this request');
      // Check the latest copy first: the borrower may have cancelled it,
      // or it may already be answered on another phone.
      _errorMessage = await _checkStillPending(loan.id);
      if (_errorMessage == null) {
        await _loanService.updateStatus(loan.id, newStatus);
        // Show the new status at once, even before the reload below.
        _replaceLoan(
          Loan.fromMap(loan.id, {...loan.toMap(), 'status': newStatus}),
        );
        success = true;
        // Tell the borrower whether their request was accepted or rejected.
        final bool isAccepted = newStatus == Loan.accepted;
        await _notifyOtherUser(
          me: me,
          toUserId: loan.borrowerId,
          loanId: loan.id,
          type: isAccepted
              ? NotificationModel.accepted
              : NotificationModel.rejected,
          message:
              '${me.username} ${isAccepted ? 'accepted' : 'rejected'} '
              'your request for '
              '${Formatters.currency(loan.amount)}',
        );
      }
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    // Read the loans again from Firestore so this loan and the Loans list
    // show exactly what is saved. Stay busy until then (no double taps).
    await loadMyLoans();
    _isBusy = false;
    notifyListeners();
    return success;
  }

  /// The borrower cancels their own pending request, which deletes it.
  /// Returns true if it worked; if not, the reason is in [errorMessage].
  Future<bool> deleteLoan(Loan loan) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }
    // Section 6: only the borrower can cancel, and only while pending.
    if (loan.borrowerId != me.uid) {
      _errorMessage = 'Only the borrower can cancel this request.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet('cancel this request');
      // The lender may have accepted it a moment ago; then it can't be
      // cancelled any more.
      _errorMessage = await _checkStillPending(loan.id);
      if (_errorMessage == null) {
        await _loanService.deleteLoan(loan.id);
        _loans = _loans.where((Loan l) => l.id != loan.id).toList();
        success = true;
      }
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    await loadMyLoans();
    _isBusy = false;
    notifyListeners();
    return success;
  }

  /// The lender closes a fully paid loan: status accepted -> paid.
  /// Returns true if it worked; if not, the reason is in [errorMessage].
  Future<bool> markAsPaid(Loan loan) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }
    // Section 6: only the lender can mark a loan as paid.
    if (loan.lenderId != me.uid) {
      _errorMessage = 'Only the lender can mark this loan as paid.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet('mark this loan as paid');
      // Check the latest loan and payments, not our copies: the borrower
      // may have added a new payment a moment ago.
      final Loan? latest = await _loanService.getLoan(loan.id);
      if (latest == null) {
        _errorMessage = 'This loan no longer exists.';
      } else if (latest.status != Loan.accepted) {
        _errorMessage = 'Only an accepted loan can be marked as paid.';
      } else {
        final List<Payment> payments = await _loanService.getPayments(loan.id);
        if (!_isPaidInFull(latest, payments)) {
          _errorMessage =
              'The loan can be marked as paid only when the '
              'remaining amount is Rs. 0.00 and all payments are confirmed.';
        } else {
          await _loanService.updateStatus(loan.id, Loan.paid);
          // Show the new status at once, even before the reload below.
          _replaceLoan(
            Loan.fromMap(loan.id, {...latest.toMap(), 'status': Loan.paid}),
          );
          success = true;
          await _notifyOtherUser(
            me: me,
            toUserId: loan.borrowerId,
            loanId: loan.id,
            type: NotificationModel.paid,
            message:
                '${me.username} marked your loan of '
                '${Formatters.currency(loan.amount)} as paid',
          );
        }
      }
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    // Stay busy until the new data is loaded. Otherwise the buttons work
    // again too early, and a second tap could save the same thing twice.
    await _refreshAfterPaymentChange(loan.id);
    _isBusy = false;
    notifyListeners();
    return success;
  }

  /// Finds the loan a notification is about, so the Notifications screen
  /// can open Loan Detail. Returns null if it can't, and the reason is in
  /// [errorMessage].
  Future<Loan?> findLoanForNotification(String loanId) async {
    _errorMessage = null;
    // Read my loans again first, so Loan Detail shows the latest status
    // (e.g. a request that was just accepted).
    // We don't read the single loan with getLoan(): for a cancelled
    // (deleted) loan the security rules answer "permission denied", which
    // would be a confusing message. The list query has no such problem.
    await loadMyLoans();

    final Loan? loan = loanById(loanId);
    if (loan == null) {
      _errorMessage =
          _loadErrorMessage ??
          'This loan no longer exists. The request may have been cancelled.';
      notifyListeners();
    }
    return loan;
  }

  /// The lender reminds the borrower about an accepted loan. This creates a
  /// "reminder" notification for the borrower. Returns true if it worked;
  /// if not, the reason is in [errorMessage].
  Future<bool> sendReminder(Loan loan) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }
    // Section 6: only the lender can send a reminder.
    if (loan.lenderId != me.uid) {
      _errorMessage = 'Only the lender can send a reminder.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet('send a reminder');
      // Use the latest loan, so the reminder shows the real remaining
      // amount and is not sent for a loan that is already paid.
      final Loan? latest = await _loanService.getLoan(loan.id);
      if (latest == null) {
        _errorMessage = 'This loan no longer exists.';
      } else if (latest.status != Loan.accepted) {
        _errorMessage = 'Reminders can only be sent for an accepted loan.';
      } else if (_roundMoney(latest.remainingAmount) <= 0) {
        _errorMessage = 'Nothing is left to pay on this loan.';
      } else {
        // Unlike the other actions, the notification IS the action here,
        // so if it fails we tell the user.
        await _notificationService.createNotification(
          toUserId: latest.borrowerId,
          fromUserId: me.uid,
          fromUsername: me.username,
          loanId: latest.id,
          type: NotificationModel.reminder,
          message:
              '${me.username} reminded you: '
              '${Formatters.currency(latest.remainingAmount)} '
              'due on ${Formatters.date(latest.dueDate)}',
        );
        success = true;
      }
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } on NotificationException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    _isBusy = false;
    notifyListeners();
    return success;
  }

  /// True when the remaining amount is 0 and no payment is waiting for
  /// confirmation. Rounded to cents to avoid tiny decimal errors.
  bool _isPaidInFull(Loan loan, List<Payment> payments) {
    final bool allConfirmed = payments.every((Payment p) => p.confirmed);
    return allConfirmed && _roundMoney(loan.remainingAmount) <= 0;
  }

  /// Reads the loan again and returns an error message if it is no longer
  /// a pending request, or null if it is still pending.
  Future<String?> _checkStillPending(String loanId) async {
    final Loan? latest = await _loanService.getLoan(loanId);
    if (latest == null) {
      return 'This loan request no longer exists.';
    }
    if (latest.status != Loan.pending) {
      return 'This request has already been answered.';
    }
    return null;
  }

  /// Puts [updated] in place of the loan with the same id in my list.
  void _replaceLoan(Loan updated) {
    _loans = _loans.map((Loan l) => l.id == updated.id ? updated : l).toList();
  }
  // ---------- Payments ----------

  /// Loads the payments of one loan, e.g. when Loan Detail opens.
  Future<void> loadPayments(String loanId) async {
    // A different loan than before: forget the old loan's payments first.
    if (_paymentsLoanId != loanId) {
      _payments = [];
      _paymentsLoanId = loanId;
    }
    _isLoadingPayments = true;
    _paymentsErrorMessage = null;
    notifyListeners();

    try {
      final List<Payment> loaded = await _loanService.getPayments(loanId);
      // The user may have opened another loan while we were waiting.
      if (_paymentsLoanId == loanId) {
        _payments = loaded;
      }
    } on LoanException catch (e) {
      _paymentsErrorMessage = e.message;
    } catch (e) {
      _paymentsErrorMessage = 'Something went wrong. Please try again.';
    }

    _isLoadingPayments = false;
    notifyListeners();
  }

  /// The borrower records a payment they made outside the app. It is saved
  /// with confirmed = false. Returns true if it worked; if not, the reason
  /// is in [errorMessage].
  Future<bool> addPayment(Loan loan, double amount, DateTime date) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }
    // Section 6: only the borrower adds payments.
    if (loan.borrowerId != me.uid) {
      _errorMessage = 'Only the borrower can add a payment.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet('add a payment');
      // Use the latest loan and payments from Firestore, not our copies:
      // the lender may have confirmed a payment in the meantime.
      final Loan? latest = await _loanService.getLoan(loan.id);
      if (latest == null) {
        _errorMessage = 'This loan no longer exists.';
      } else if (latest.status != Loan.accepted) {
        _errorMessage = 'Payments can only be added to an accepted loan.';
      } else {
        final List<Payment> payments = await _loanService.getPayments(loan.id);
        final double left = _leftToAdd(latest, payments);
        if (_roundMoney(amount) > left) {
          _errorMessage =
              'The amount is more than what is left to pay '
              '(${Formatters.currency(left)}).';
        } else {
          await _loanService.addPayment(loan.id, amount, date);
          success = true;
          await _notifyOtherUser(
            me: me,
            toUserId: loan.lenderId,
            loanId: loan.id,
            type: NotificationModel.payment,
            message:
                '${me.username} added a payment of '
                '${Formatters.currency(amount)}',
          );
        }
      }
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    // Stay busy until the new data is loaded. Otherwise the buttons work
    // again too early, and a second tap could save the same thing twice.
    await _refreshAfterPaymentChange(loan.id);
    _isBusy = false;
    notifyListeners();
    return success;
  }

  /// The borrower deletes one of their payments that is not confirmed yet.
  Future<bool> deletePayment(Loan loan, Payment payment) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }
    if (loan.borrowerId != me.uid) {
      _errorMessage = 'Only the borrower can delete a payment.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet('delete this payment');
      // The lender may have confirmed it a moment ago. A confirmed payment
      // is already counted in paidAmount, so it must not be deleted.
      final Payment? latest = await _loanService.getPayment(
        loan.id,
        payment.id,
      );
      if (latest == null) {
        _errorMessage = 'This payment was already deleted.';
      } else if (latest.confirmed) {
        _errorMessage = 'This payment is confirmed and cannot be deleted.';
      } else {
        await _loanService.deletePayment(loan.id, payment.id);
        success = true;
      }
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    // Stay busy until the new data is loaded. Otherwise the buttons work
    // again too early, and a second tap could save the same thing twice.
    await _refreshAfterPaymentChange(loan.id);
    _isBusy = false;
    notifyListeners();
    return success;
  }

  /// The lender confirms they received a payment. This marks it confirmed
  /// and adds its amount to the loan's paidAmount.
  Future<bool> confirmPayment(Loan loan, Payment payment) async {
    final UserModel? me = _user;
    if (me == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }
    // Section 6: only the lender confirms payments.
    if (loan.lenderId != me.uid) {
      _errorMessage = 'Only the lender can confirm a payment.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet('confirm this payment');
      // Read both again. This stops a payment being counted twice (e.g.
      // the lender taps Confirm on two phones) or a deleted one counted.
      final Payment? latestPayment = await _loanService.getPayment(
        loan.id,
        payment.id,
      );
      final Loan? latestLoan = await _loanService.getLoan(loan.id);

      if (latestPayment == null) {
        _errorMessage = 'This payment was deleted by the borrower.';
      } else if (latestPayment.confirmed) {
        _errorMessage = 'This payment is already confirmed.';
      } else if (latestLoan == null) {
        _errorMessage = 'This loan no longer exists.';
      } else if (latestLoan.status != Loan.accepted) {
        _errorMessage = 'Payments can only be confirmed on an accepted loan.';
      } else if (_roundMoney(latestPayment.amount) >
          _roundMoney(latestLoan.remainingAmount)) {
        // Safety check: paidAmount must never go above the loan amount.
        _errorMessage = 'This payment is more than the remaining amount.';
      } else {
        await _loanService.confirmPayment(loan.id, latestPayment);
        success = true;
        await _notifyOtherUser(
          me: me,
          toUserId: loan.borrowerId,
          loanId: loan.id,
          type: NotificationModel.confirmed,
          message:
              '${me.username} confirmed your payment of '
              '${Formatters.currency(latestPayment.amount)}',
        );
      }
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    // Stay busy until the new data is loaded. Otherwise the buttons work
    // again too early, and a second tap could save the same thing twice.
    await _refreshAfterPaymentChange(loan.id);
    _isBusy = false;
    notifyListeners();
    return success;
  }

  /// Stops an action when the phone is offline, with a clear message.
  /// Called first inside every action's try block. [action] finishes the
  /// sentence, e.g. "send a loan request".
  /// This matters because an offline Firestore save does not fail: it would
  /// wait in a queue and be sent later without the user knowing.
  Future<void> _requireInternet(String action) async {
    if (await _connectivityService.isOffline()) {
      throw LoanException(
        "You're offline. Connect to the internet to $action.",
      );
    }
  }

  /// Creates a notification for the other user of a loan.
  /// It is called only AFTER the main action has been saved. If saving the
  /// notification fails, the main action still counts as done, so the
  /// error is only logged and never shown to the user or thrown again.
  Future<void> _notifyOtherUser({
    required UserModel me,
    required String toUserId,
    required String loanId,
    required String type,
    required String message,
  }) async {
    try {
      await _notificationService.createNotification(
        toUserId: toUserId,
        fromUserId: me.uid,
        fromUsername: me.username,
        loanId: loanId,
        type: type,
        message: message,
      );
    } catch (e) {
      debugPrint('Could not create "$type" notification: $e');
    }
  }

  /// After a payment changes, read the payments and the loans again, so the
  /// history, paidAmount, progress bar and Loans list all show saved data.
  Future<void> _refreshAfterPaymentChange(String loanId) async {
    await loadPayments(loanId);
    await loadMyLoans();
  }

  /// Sum of the payments in [payments] that are not confirmed yet.
  double _sumUnconfirmed(List<Payment> payments) {
    double total = 0;
    for (final Payment p in payments) {
      if (!p.confirmed) total += p.amount;
    }
    return total;
  }

  /// amount - paidAmount - unconfirmed payments, never below 0.
  double _leftToAdd(Loan loan, List<Payment> payments) {
    final double left = _roundMoney(
      loan.remainingAmount - _sumUnconfirmed(payments),
    );
    return left < 0 ? 0 : left;
  }

  /// Rounds to whole cents. Doubles can't store some decimals exactly
  /// (0.1 + 0.2 = 0.30000000000000004), so we round before comparing
  /// money, otherwise "Rs. 0.30 left" could reject a Rs. 0.30 payment.
  double _roundMoney(double value) => (value * 100).round() / 100;
}
