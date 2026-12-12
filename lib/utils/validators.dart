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

  /// Used on Login: only checks the field is not empty.
  static String? requiredField(String? value, String fieldName) {
    if ((value ?? '').trim().isEmpty) {
      return 'Please enter your $fieldName';
    }
    return null;
  }
}
