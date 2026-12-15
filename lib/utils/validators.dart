/// Form validation rules (PROJECT_PLAN.md section 8).
/// Each method returns an error message to show under the field,
/// or null when the value is valid (this is what Flutter's validator expects).
class Validators {
  // Lowercase letters, numbers and underscore only.
  static final RegExp _usernamePattern = RegExp(r'^[a-z0-9_]+$');

  // A simple check: something@something.something
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? username(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Please enter a username';
    }
    if (!_usernamePattern.hasMatch(text)) {
      return 'Use only lowercase letters, numbers and _';
    }
    if (text.length < 3 || text.length > 20) {
      return 'Username must be 3 to 20 characters';
    }
    return null;
  }

  static String? email(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Please enter your email';
    }
    if (!_emailPattern.hasMatch(text)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  /// Used on Register. 6 is Firebase's minimum password length.
  static String? newPassword(String? value) {
    final String text = value ?? '';
    if (text.isEmpty) {
      return 'Please enter a password';
    }
    if (text.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Title of a cash entry: required.
  static String? title(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return 'Please enter a title';
    }
    return null;
  }

  /// Money amount: must be a number greater than 0. Commas are allowed,
  /// so "5,000" is read as 5000. Used for cash entries and later for loans.
  static String? amount(String? value) {
    final String text = (value ?? '').trim().replaceAll(',', '');
    if (text.isEmpty) {
      return 'Please enter an amount';
    }
    final double? number = double.tryParse(text);
    // isFinite rejects words Dart also accepts as numbers: "NaN", "Infinity".
    if (number == null || !number.isFinite) {
      return 'Please enter a valid number';
    }
    if (number <= 0) {
      return 'Amount must be greater than 0';
    }
    return null;
  }

  /// Payment amount: a valid amount (see [amount]) that is not more than
  /// [maxAmount], the part of the loan that is still left to pay.
  static String? paymentAmount(String? value, double maxAmount) {
    final String? basicError = amount(value);
    if (basicError != null) {
      return basicError;
    }
    final double number = double.parse(value!.trim().replaceAll(',', ''));
    // Compare whole cents, so tiny decimal errors don't block a valid amount.
    if ((number * 100).round() > (maxAmount * 100).round()) {
      return 'Amount cannot be more than what is left to pay';
    }
    return null;
  }

  /// Due date of a loan: required and must be in the future.
  /// Only the day matters, so "today" is not allowed but "tomorrow" is.
  static String? dueDate(DateTime? value) {
    if (value == null) {
      return 'Please choose a due date';
    }
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime day = DateTime(value.year, value.month, value.day);
    if (!day.isAfter(today)) {
      return 'Due date must be in the future';
    }
    return null;
  }

  /// Used on Login: only checks the field is not empty.
  static String? requiredField(String? value, String fieldName) {
    if ((value ?? '').trim().isEmpty) {
      return 'Please enter your $fieldName';
    }
    return null;
  }
}
