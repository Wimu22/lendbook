import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notification_model.dart';
import '../utils/network_constants.dart';
import 'notification_exception.dart';

/// Talks to the Firestore "notifications" collection.
///
/// Every method throws a [NotificationException] with a friendly message
/// when something goes wrong.
class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Shortcut to the notifications collection.
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection('notifications');

  /// Saves a new notification for [toUserId].
  /// fromUserId must be the logged-in user, otherwise the security rules
  /// refuse it (so nobody can send a notification in someone else's name).
  Future<void> createNotification({
    required String toUserId,
    required String fromUserId,
    required String fromUsername,
    required String loanId,
    required String type,
    required String message,
  }) async {
    try {
      final NotificationModel notification = NotificationModel(
        id: '', // Firestore creates the id in add()
        toUserId: toUserId,
        fromUserId: fromUserId,
        fromUsername: fromUsername,
        loanId: loanId,
        type: type,
        message: message,
        isRead: false,
        createdAt: DateTime.now(),
      );
      await _notifications
          .add(notification.toMap())
          .timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toNotificationException(
        e,
        'Could not save the notification. Please try again.',
      );
    }
  }

  /// Returns every notification sent to [uid], newest first.
  Future<List<NotificationModel>> getMyNotifications(String uid) async {
    try {
      // No orderBy here: where + orderBy on a different field would need a
      // composite index in Firestore. Sorting in Dart is just as easy.
      final QuerySnapshot<Map<String, dynamic>> result = await _notifications
          .where('toUserId', isEqualTo: uid)
          .get();
      // Offline, a list that was never loaded on this phone comes back
      // EMPTY instead of failing. Say "no internet", not "no notifications".
      if (result.docs.isEmpty && result.metadata.isFromCache) {
        throw NotificationException(
          'No internet connection. Please check your connection and try again.',
        );
      }

      final List<NotificationModel> notifications = [];
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in result.docs) {
        notifications.add(NotificationModel.fromMap(doc.id, doc.data()));
      }
      notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return notifications;
    } catch (e) {
      throw _toNotificationException(
        e,
        'Could not load your notifications. Please try again.',
      );
    }
  }

  /// Marks one notification as read.
  /// Only "isRead" is sent, because the security rules do not allow
  /// changing the other fields.
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notifications
          .doc(notificationId)
          .update({'isRead': true})
          .timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toNotificationException(
        e,
        'Could not mark the notification as read. Please try again.',
      );
    }
  }

  /// Marks several notifications as read in one go.
  Future<void> markAllAsRead(List<String> notificationIds) async {
    if (notificationIds.isEmpty) return;
    try {
      // A batch sends all the updates together: either all of them are
      // saved or none are, and it is one request instead of many.
      final WriteBatch batch = _firestore.batch();
      for (final String id in notificationIds) {
        batch.update(_notifications.doc(id), {'isRead': true});
      }
      await batch.commit().timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toNotificationException(
        e,
        'Could not mark the notifications as read. Please try again.',
      );
    }
  }

  /// Turns any error into a [NotificationException] with a message a user
  /// understands. [fallback] is used when the error is not one we know.
  NotificationException _toNotificationException(
    Object error,
    String fallback,
  ) {
    if (error is NotificationException) {
      return error;
    }

    if (error is TimeoutException) {
      return NotificationException(NetworkConstants.slowSaveMessage);
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'unavailable':
          return NotificationException(
            'No internet connection. Please check your connection and try again.',
          );
        case 'permission-denied':
          return NotificationException(
            'You do not have permission to do this.',
          );
      }
    }

    return NotificationException(fallback);
  }
}
