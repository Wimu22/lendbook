import 'package:flutter/foundation.dart';

import '../models/cash_entry.dart';
import '../services/cash_exception.dart';
import '../services/cash_service.dart';

/// Holds the logged-in user's cash book entries and works out the totals.
/// Screens call these methods; this class calls CashService and then
/// notifyListeners() so the screens rebuild.
class CashProvider extends ChangeNotifier {
  final CashService _cashService = CashService();

  // uid of the logged-in user, or null when nobody is logged in.
  // Set by setUser(), which main.dart calls whenever AuthProvider changes.
  String? _userId;
  List<CashEntry> _entries = [];
  String? _errorMessage;

  /// The entries, newest first (CashService sorts them).
  List<CashEntry> get entries => _entries;

  /// The last friendly error message, or null if the last action worked.
  String? get errorMessage => _errorMessage;

  /// Sum of all income amounts.
  double get totalIncome {
    double total = 0;
    for (final CashEntry entry in _entries) {
      if (entry.isIncome) total += entry.amount;
    }
    return total;
  }

  /// Sum of all expense amounts.
  double get totalExpense {
    double total = 0;
    for (final CashEntry entry in _entries) {
      if (!entry.isIncome) total += entry.amount;
    }
    return total;
  }

  /// Money left = income − expenses. Can be negative if more was spent.
  double get balance => totalIncome - totalExpense;

  /// Called by main.dart every time the login changes.
  /// When a different user logs in (or someone logs out), the old user's
  /// entries are thrown away so nobody sees another person's cash book.
  void setUser(String? userId) {
    if (userId == _userId) return; // same user: nothing to do
    _userId = userId;
    _entries = [];
    _errorMessage = null;
    // No notifyListeners() here: this runs while Flutter is building, and
    // notifying during a build causes an error. Screens that read the
    // provider after this will see the new data anyway.
    if (userId != null) _loadFromService();
  }

  /// Reloads the entries from the phone, e.g. when the Cash Book opens.
  void loadEntries() {
    _errorMessage = null;
    _loadFromService();
    notifyListeners();
  }

  /// Saves a new entry for the logged-in user. Returns true if it worked;
  /// if not, the reason is in [errorMessage].
  Future<bool> addEntry({
    required String title,
    required double amount,
    required String type,
    required DateTime date,
    String note = '',
  }) async {
    return _run((String userId) async {
      // The provider fills in id and userId so screens never have to.
      final CashEntry entry = CashEntry(
        id: CashService.generateId(),
        userId: userId,
        title: title.trim(),
        amount: amount,
        type: type,
        date: date,
        note: note.trim(),
      );
      await _cashService.addEntry(entry);
    });
  }

  /// Saves changes to an existing entry (same id). Returns true if it worked.
  Future<bool> updateEntry(CashEntry entry) async {
    return _run((String userId) async {
      // Only the logged-in user's own entries may be changed.
      if (entry.userId != userId) {
        throw CashException('This entry could not be found.');
      }
      await _cashService.updateEntry(entry);
    });
  }

  /// Deletes the entry with [id]. Returns true if it worked.
  Future<bool> deleteEntry(String id) async {
    return _run((String userId) async {
      await _cashService.deleteEntry(id, userId);
    });
  }

  /// Puts a deleted entry back, with the same id (used by the Undo button).
  Future<bool> restoreEntry(CashEntry entry) async {
    return _run((String userId) async {
      // Only the logged-in user's own entries may be restored.
      if (entry.userId != userId) {
        throw CashException('This entry could not be restored.');
      }
      await _cashService.addEntry(entry);
    });
  }

  /// Reads this user's entries from CashService into [_entries].
  /// Only sets [_errorMessage] if loading fails, so an earlier error is kept.
  /// Does not call notifyListeners(); the caller decides when to.
  void _loadFromService() {
    final String? userId = _userId;
    if (userId == null) return;
    try {
      _entries = _cashService.getAllEntries(userId);
    } on CashException catch (e) {
      _errorMessage = e.message;
    }
  }

  /// Shared steps for add, update and delete: make sure someone is logged
  /// in, run the action, reload the list so it stays sorted and the totals
  /// update, and remember a friendly error if it fails.
  Future<bool> _run(Future<void> Function(String userId) action) async {
    final String? userId = _userId;
    if (userId == null) {
      _errorMessage = 'Please log in again.';
      notifyListeners();
      return false;
    }

    bool success = false;
    try {
      await action(userId);
      _errorMessage = null;
      success = true;
    } on CashException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    // Reload even after an error, so the list matches what is really saved.
    _loadFromService();
    notifyListeners();
    return success;
  }
}
