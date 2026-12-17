/// An error with a message that is safe and friendly to show to the user.
/// NotificationService turns technical Firestore errors into this, so
/// providers and screens never have to understand Firestore error codes.
class NotificationException implements Exception {
  final String message;

  NotificationException(this.message);

  @override
  String toString() => message;
}
