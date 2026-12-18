import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/loan.dart';
import '../utils/formatters.dart';

/// Schedules local reminders ON THIS PHONE with flutter_local_notifications
/// (PROJECT_PLAN.md section 6 "Local reminders"). No internet or Firebase
/// is needed: Android itself shows the notification at the chosen time,
/// even if the app is closed.
class ReminderService {
  // The plugin is a single shared object for the whole app.
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // How Android groups our notifications. The user sees the channel name
  // in the phone's settings and can turn it off there.
  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'loan_reminders',
        'Loan reminders',
        channelDescription: 'Reminders before a loan is due',
        importance: Importance.high,
        priority: Priority.high,
      );
  static const NotificationDetails _details = NotificationDetails(
    android: _androidDetails,
  );

  // Reminders are shown at 9:00 AM (section 7).
  static const int _reminderHour = 9;

  // Each loan gets 3 reminders (3 days before, 1 day before, due day).
  // Their ids are loanNumber * 10 + 0, 1 or 2, so ids ending in 3..9 are
  // never used by loans. The test reminder uses 9, so it can't clash.
  static const int _remindersPerLoan = 3;
  static const int _testReminderId = 9;

  /// Gets the plugin ready. Called once in main.dart before runApp().
  static Future<void> init() async {
    const InitializationSettings settings = InitializationSettings(
      // The small icon in the status bar (res/drawable/ic_notification.xml).
      // Android only uses its shape, so our solid red app icon would show
      // as a plain white square here.
      android: AndroidInitializationSettings('ic_notification'),
    );
    await _plugin.initialize(settings: settings);
  }

  /// Asks the user to allow notifications. Only Android 13+ shows a
  /// question; older versions allow notifications by default.
  /// Returns true if notifications are allowed.
  Future<bool> requestPermission() async {
    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    // Not Android (we only support Android): nothing to ask.
    if (android == null) return true;
    final bool? granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  /// Replaces the reminders of one loan: cancels the old ones, then
  /// schedules new ones at 9:00 AM 3 days before, 1 day before and on the
  /// due date. Times that are already in the past are skipped.
  Future<void> scheduleLoanReminders(Loan loan) async {
    await cancelLoanReminders(loan.id);

    final DateTime due = loan.dueDate;
    final String amount = Formatters.currency(loan.remainingAmount);
    final String body =
        'You owe @${loan.lenderUsername} $amount. '
        'Due on ${Formatters.date(due)}.';

    // [daysBefore] for slot 0, 1 and 2, with a matching title.
    const List<int> daysBefore = [3, 1, 0];
    const List<String> titles = [
      'Loan due in 3 days',
      'Loan due tomorrow',
      'Loan due today',
    ];

    final DateTime now = DateTime.now();
    for (int slot = 0; slot < _remindersPerLoan; slot++) {
      // DateTime handles going back over a month end by itself
      // (e.g. day 2 minus 3 days becomes the last days of last month).
      final DateTime time = DateTime(
        due.year,
        due.month,
        due.day - daysBefore[slot],
        _reminderHour,
      );
      if (time.isBefore(now)) continue; // already in the past: skip

      await _schedule(
        id: _idFor(loan.id, slot),
        title: titles[slot],
        body: body,
        time: time,
      );
    }
  }

  /// Cancels all 3 reminders of a loan (e.g. when it is paid).
  /// Cancelling a reminder that was never scheduled does nothing, so this
  /// is always safe to call.
  Future<void> cancelLoanReminders(String loanId) async {
    for (int slot = 0; slot < _remindersPerLoan; slot++) {
      await _plugin.cancel(id: _idFor(loanId, slot));
    }
  }

  /// Schedules a demo reminder 10 seconds from now, through the same
  /// scheduling code as the real reminders.
  Future<void> scheduleTestReminder() async {
    await _schedule(
      id: _testReminderId,
      title: 'Test reminder',
      body: 'This is how LendBook reminds you before a loan is due.',
      time: DateTime.now().add(const Duration(seconds: 10)),
    );
  }

  /// Asks Android to show a notification at [time].
  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required DateTime time,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      // zonedSchedule needs a TZDateTime (a time with a time zone).
      // We convert our local time to the SAME moment in UTC, so we don't
      // need to know the phone's time zone name: 9:00 AM in Sri Lanka is
      // 3:30 AM UTC, and Android shows it at 9:00 AM local time.
      scheduledDate: tz.TZDateTime.from(time, tz.UTC),
      notificationDetails: _details,
      // Inexact: Android may show it a little late to save battery, but
      // we don't need the special "exact alarm" permission.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// A stable notification id for one reminder of a loan. The same loan id
  /// always gives the same number, so scheduling again REPLACES the old
  /// reminder instead of adding a second one.
  int _idFor(String loanId, int slot) {
    // Dart's String.hashCode may change between app runs, so we build our
    // own simple hash from the letters of the id.
    int hash = 0;
    for (final int code in loanId.codeUnits) {
      hash = (hash * 31 + code) % 200000000;
    }
    // Max 1,999,999,992: still fits in Android's 32-bit notification id.
    return hash * 10 + slot;
  }
}
