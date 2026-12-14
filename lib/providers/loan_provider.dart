import 'package:flutter/foundation.dart';

import '../models/loan.dart';
import '../models/user_model.dart';
import '../services/loan_exception.dart';
import '../services/loan_service.dart';

/// Holds the logged-in user's loans (both lent and borrowed) and the
/// loading / error state for the loan screens.
/// Screens call these methods; this class calls LoanService and then
/// notifyListeners() so the screens rebuild.
class LoanProvider extends ChangeNotifier {
  final LoanService _loanService = LoanService();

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

  /// True while searching for a user or sending a request
  /// (disable the buttons so the user can't tap twice).
  bool get isBusy => _isBusy;

  /// The last friendly error message from searchUser or createLoanRequest,
  /// or null if the last action worked.
  String? get errorMessage => _errorMessage;

  /// Why the loan list could not be loaded, or null if it loaded fine.
  /// Kept apart from [errorMessage], so a failed user search on the New
  /// Loan Request screen does not show up as an error on the Loans list.
  String? get loadErrorMessage => _loadErrorMessage;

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

    try {
      final List<Loan> loaded = await _loanService.getMyLoans(user.uid);
      // While we were waiting for Firestore, the user might have logged
      // out or switched account. Then these loans are not theirs: ignore.
      if (_user?.uid != user.uid) return;
      _loans = loaded;
    } on LoanException catch (e) {
      _loadErrorMessage = e.message;
    } catch (e) {
      _loadErrorMessage = 'Something went wrong. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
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
    } on LoanException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    _isBusy = false;
    notifyListeners();
    return success;
  }
}
