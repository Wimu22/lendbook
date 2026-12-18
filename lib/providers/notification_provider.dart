import 'package:flutter/foundation.dart';

import '../models/notification_model.dart';
import '../services/connectivity_service.dart';
import '../services/notification_exception.dart';
import '../services/notification_service.dart';

/// Holds the logged-in user's notifications, the unread count for the
/// badge on the bottom navigation, and the loading / error state.
/// Screens call these methods; this class calls NotificationService and
/// then notifyListeners() so the screens rebuild.
class NotificationProvider extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  final ConnectivityService _connectivityService = ConnectivityService();

  // The logged-in user's uid, or null when nobody is logged in.
  // Set by setUser(), which main.dart calls whenever AuthProvider changes.
  String? _uid;
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  bool _isMarkingAll = false;
  String? _loadErrorMessage;
  String? _errorMessage;

  /// My notifications, newest first (NotificationService sorts them).
  List<NotificationModel> get notifications => _notifications;

  /// How many notifications I have not read yet (shown on the badge).
  int get unreadCount {
    return _notifications.where((NotificationModel n) => !n.isRead).length;
  }

  /// True while the list is being loaded (show a loading indicator).
  bool get isLoading => _isLoading;

  /// True while "Mark all as read" is being saved (disable its button).
  bool get isMarkingAll => _isMarkingAll;

  /// Why the list could not be loaded, or null if it loaded fine.
  String? get loadErrorMessage => _loadErrorMessage;

  /// Why the last "mark as read" action failed, or null if it worked.
  String? get errorMessage => _errorMessage;

  /// Called by main.dart every time the login changes. A different user's
  /// notifications are thrown away so nobody sees someone else's.
  void setUser(String? uid) {
    if (uid == _uid) return; // same user: nothing to do
    _uid = uid;
    _notifications = [];
    _isLoading = false;
    _isMarkingAll = false;
    _loadErrorMessage = null;
    _errorMessage = null;
    // No notifyListeners() here: this runs while Flutter is building.
    // The Notifications screen loads the list when it opens.
  }

  /// Loads my notifications from Firestore, e.g. when the app opens, when
  /// the Notifications tab is selected, or on pull to refresh.
  Future<void> loadMyNotifications() async {
    final String? uid = _uid;
    if (uid == null) return;

    _isLoading = true;
    _loadErrorMessage = null;
    notifyListeners();

    try {
      final List<NotificationModel> loaded = await _notificationService
          .getMyNotifications(uid);
      // The user may have logged out or switched account while we waited.
      if (_uid != uid) return;
      _notifications = loaded;
    } on NotificationException catch (e) {
      _loadErrorMessage = e.message;
    } catch (e) {
      _loadErrorMessage = 'Something went wrong. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Marks one notification as read. Returns true if it worked; if not,
  /// the reason is in [errorMessage].
  Future<bool> markAsRead(NotificationModel notification) async {
    // Already read: no need to write to Firestore again.
    if (notification.isRead) return true;

    _errorMessage = null;
    bool success = false;
    try {
      await _requireInternet();
      await _notificationService.markAsRead(notification.id);
      // Update our copy so the bold text, dot and badge go away at once.
      _notifications = _notifications.map((NotificationModel n) {
        return n.id == notification.id ? _asRead(n) : n;
      }).toList();
      success = true;
    } on NotificationException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    notifyListeners();
    return success;
  }

  /// Marks every unread notification as read. Returns true if it worked;
  /// if not, the reason is in [errorMessage].
  Future<bool> markAllAsRead() async {
    final List<String> unreadIds = [];
    for (final NotificationModel n in _notifications) {
      if (!n.isRead) unreadIds.add(n.id);
    }
    if (unreadIds.isEmpty) return true;

    _isMarkingAll = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await _requireInternet();
      await _notificationService.markAllAsRead(unreadIds);
      _notifications = _notifications.map(_asRead).toList();
      success = true;
    } on NotificationException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    _isMarkingAll = false;
    notifyListeners();
    return success;
  }

  /// Stops an action when the phone is offline. An offline Firestore save
  /// does not fail, it just waits, so we have to check this ourselves.
  Future<void> _requireInternet() async {
    if (await _connectivityService.isOffline()) {
      throw NotificationException(
        "You're offline. Connect to the internet to mark notifications as "
        'read.',
      );
    }
  }

  /// A copy of [n] with isRead = true. (The model's fields are final, so we
  /// build a new one instead of changing it.)
  NotificationModel _asRead(NotificationModel n) {
    return NotificationModel.fromMap(n.id, {...n.toMap(), 'isRead': true});
  }
}
