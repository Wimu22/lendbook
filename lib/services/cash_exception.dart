/// An error with a message that is safe and friendly to show to the user.
/// CashService turns technical Hive errors into this, so providers and
/// screens never have to understand Hive errors.
class CashException implements Exception {
  final String message;

  CashException(this.message);

  @override
  String toString() => message;
}
