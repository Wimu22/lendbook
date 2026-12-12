import 'package:cloud_firestore/cloud_firestore.dart';

/// One LendBook user, stored in Firestore at users/{uid}.
class UserModel {
  final String uid;
  final String username; // always lowercase and unique
  final String displayName;
  final String email;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.username,
    required this.displayName,
    required this.email,
    required this.createdAt,
  });

  /// Converts the user into a Map so it can be saved in Firestore.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'username': username,
      'displayName': displayName,
      'email': email,
      // Firestore stores dates as Timestamp, not DateTime.
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Builds a user from a Map read from Firestore.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    // createdAt can be missing or null if a document was saved incorrectly,
    // so fall back to "now" instead of crashing.
    final Object? created = map['createdAt'];
    final DateTime createdAt =
        created is Timestamp ? created.toDate() : DateTime.now();

    return UserModel(
      uid: map['uid'] ?? '',
      username: map['username'] ?? '',
      displayName: map['displayName'] ?? '',
      email: map['email'] ?? '',
      createdAt: createdAt,
    );
  }
}
