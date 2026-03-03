/// Utility extension on [String?] for common form validations.
extension StringValidators on String? {
  /// Returns `true` if the string is null or empty after trimming.
  bool get isNullOrEmpty => this == null || this!.trim().isEmpty;
}

/// Form field validators used across the app.
class Validators {
  Validators._();

  /// Validates an email address format.
  static String? email(String? value) {
    if (value.isNullOrEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$');
    if (!emailRegex.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Validates a password (minimum 6 characters).
  static String? password(String? value) {
    if (value.isNullOrEmpty) {
      return 'Password is required';
    }
    if (value!.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Validates a full name (non-empty).
  static String? fullName(String? value) {
    if (value.isNullOrEmpty) {
      return 'Full name is required';
    }
    if (value!.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  /// Validates a task title (non-empty).
  static String? taskTitle(String? value) {
    if (value.isNullOrEmpty) {
      return 'Task title is required';
    }
    if (value!.trim().length < 2) {
      return 'Title must be at least 2 characters';
    }
    return null;
  }
}
