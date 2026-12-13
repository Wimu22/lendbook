import 'package:hive_flutter/hive_flutter.dart';

import '../models/cash_entry.dart';
import 'cash_exception.dart';

/// Saves and loads cash book entries on the phone using Hive.
///
/// All users of this phone share ONE box called "cash_entries", but every
/// entry stores the owner's uid. Every method needs the uid, so a user can
/// only read, change or delete their own entries.
///
/// Every method throws a [CashException] with a friendly message when
/// something goes wrong.
class CashService {
  static const String boxName = 'cash_entries';

  /// Opens the box. Called once in main.dart when the app starts, so the
  /// box is ready before any screen needs it.
  static Future<void> openBox() async {
    await Hive.openBox(boxName);
  }

  /// The already-opened box. Each entry is saved with its id as the key
  /// and its Map as the value.
  Box get _box => Hive.box(boxName);

  /// Makes a new unique id. Microseconds since 1970 is unique enough for
  /// one person adding entries by hand on one phone.
  static String generateId() {
    return DateTime.now().microsecondsSinceEpoch.toString();
  }

  /// Returns all entries of [userId], newest first.
  List<CashEntry> getAllEntries(String userId) {
    try {
      final List<CashEntry> entries = [];
      for (final Object? value in _box.values) {
        // Skip anything that is not a Map (should never happen).
        if (value is! Map) continue;
        // Hive gives back Map<dynamic, dynamic>, but fromMap needs String keys.
        final CashEntry entry =
            CashEntry.fromMap(Map<String, dynamic>.from(value));
        // Only keep this user's entries, not other users of the phone.
        if (entry.userId == userId) {
          entries.add(entry);
        }
      }
      entries.sort((a, b) => b.date.compareTo(a.date));
      return entries;
    } catch (e) {
      throw CashException('Could not load your cash book. Please try again.');
    }
  }

  /// Saves a new entry.
  Future<void> addEntry(CashEntry entry) async {
    try {
      await _box.put(entry.id, entry.toMap());
    } catch (e) {
      throw CashException('Could not save the entry. Please try again.');
    }
  }

  /// Replaces an existing entry that has the same id.
  Future<void> updateEntry(CashEntry entry) async {
    try {
      if (!_isOwnedBy(entry.id, entry.userId)) {
        throw CashException('This entry could not be found.');
      }
      await _box.put(entry.id, entry.toMap());
    } on CashException {
      // Already friendly: pass it on unchanged.
      rethrow;
    } catch (e) {
      throw CashException('Could not update the entry. Please try again.');
    }
  }

  /// Deletes the entry with [id] if it belongs to [userId].
  Future<void> deleteEntry(String id, String userId) async {
    try {
      if (!_isOwnedBy(id, userId)) {
        throw CashException('This entry could not be found.');
      }
      await _box.delete(id);
    } on CashException {
      rethrow;
    } catch (e) {
      throw CashException('Could not delete the entry. Please try again.');
    }
  }

  /// True if an entry with [id] exists and belongs to [userId].
  /// Stops one user from changing another user's entries on a shared phone.
  bool _isOwnedBy(String id, String userId) {
    final Object? value = _box.get(id);
    return value is Map && value['userId'] == userId;
  }
}
