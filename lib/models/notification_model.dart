import 'package:cloud_firestore/cloud_firestore.dart';

/// One in-app notification, stored in Firestore at
/// notifications/{notificationId}. It is created for the OTHER user of a
/// loan when something happens (e.g. a new request, a confirmed payment).
/// There are no push messages: the user sees it when the app loads it.
class NotificationModel {
  // The allowed values for [type] (PROJECT_PLAN.md section 5).
  // Constants avoid typos like 'Accepted' in other files.
  static const String request = 'request';
  static const String accepted = 'accepted';
  static const String rejected = 'rejected';
  static const String payment = 'payment';
  static const String confirmed = 'confirmed';
  static const String paid = 'paid';
  static const String reminder = 'reminder';

  // The Firestore document id (not saved inside the document).
  final String id;
  final String toUserId; // who receives it
  final String fromUserId; // who caused it
  final String fromUsername;
  final String loanId; // the loan it is about
  final String type; // one of the constants above
  // Ready-to-show text, e.g. "wimu requested Rs. 10,000.00".
  final String message;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.toUserId,
    required this.fromUserId,
    required this.fromUsername,
    required this.loanId,
    required this.type,
    required this.message,
    this.isRead = false,
    required this.createdAt,
  });

  /// Converts the notification into a Map so it can be saved in Firestore.
  Map<String, dynamic> toMap() {
    return {
      'toUserId': toUserId,
      'fromUserId': fromUserId,
      'fromUsername': fromUsername,
      'loanId': loanId,
      'type': type,
      'message': message,
      'isRead': isRead,
      // Firestore stores dates as Timestamp, not DateTime.
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Builds a notification from a Firestore document's id and data.
  factory NotificationModel.fromMap(String id, Map<String, dynamic> map) {
    // createdAt can be missing if a document was saved incorrectly,
    // so fall back to "now" instead of crashing.
    final Object? createdAt = map['createdAt'];

    return NotificationModel(
      id: id,
      toUserId: map['toUserId'] ?? '',
      fromUserId: map['fromUserId'] ?? '',
      fromUsername: map['fromUsername'] ?? '',
      loanId: map['loanId'] ?? '',
      type: map['type'] ?? '',
      message: map['message'] ?? '',
      isRead: map['isRead'] == true,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
    );
  }
}
