/// An error with a message that is safe and friendly to show to the user.
/// LoanService turns technical Firestore errors into this, so providers and
/// screens never have to understand Firestore error codes.
class LoanException implements Exception {
  final String message;

  LoanException(this.message);

  @override
  String toString() => message;
}
