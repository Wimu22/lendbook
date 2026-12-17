import 'package:flutter/foundation.dart';

import '../services/reminder_service.dart';

/// Handles the reminder actions that screens start themselves: asking for
/// notification permission and sending a test reminder.
/// (The real loan reminders are scheduled by LoanProvider whenever the
/// loans load, so no screen has to remember to do it.)
class ReminderProvider extends ChangeNotifier {
  final ReminderService _reminderService = ReminderService();

  // null = not asked yet, true = allowed, false = the user said no.
  bool? _permissionGranted;

  /// Whether the user allowed notifications (null until we have asked).
  bool? get permissionGranted => _permissionGranted;

  /// Asks for notification permission (Android 13+ shows a question).
  /// Called once when the main screen opens after login.
  Future<void> requestPermission() async {
    try {
      _permissionGranted = await _reminderService.requestPermission();
    } catch (e) {
      // Not being able to ask must never stop the app from working.
      debugPrint('Could not ask for notification permission: $e');
      _permissionGranted = false;
    }
    notifyListeners();
  }

  /// Schedules a test reminder 10 seconds from now (for the demo video).
  /// Returns null if it worked, or a friendly error message if not.
  Future<String?> sendTestReminder() async {
    // Ask again here: the user may have said no at app start.
    await requestPermission();
    if (_permissionGranted != true) {
      return 'Notifications are turned off. Please allow them for LendBook '
          'in your phone settings.';
    }

    try {
      await _reminderService.scheduleTestReminder();
      return null;
    } catch (e) {
      debugPrint('Could not schedule the test reminder: $e');
      return 'Could not schedule the test reminder. Please try again.';
    }
  }
}
