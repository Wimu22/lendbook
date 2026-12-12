/// An error with a message that is safe and friendly to show to the user.
/// AuthService turns technical Firebase errors into this, so providers and
/// screens never have to understand Firebase error codes.
class AuthException implements Exception {
  final String message;

  AuthException(this.message);

  @override
  String toString() => message;
}
