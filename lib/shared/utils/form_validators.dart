/// Reusable form validators (auth + later profile/task forms).
abstract final class FormValidators {
  static final RegExp _emailRe = RegExp(r'^[\w.+\-]+@[\w\-]+\.[A-Za-z]{2,}$');

  static String? required(String? value, {String fieldName = 'This field'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? '$fieldName is required' : null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email';
    if (!_emailRe.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value, {int minLength = 6}) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter your password';
    if (v.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    return null;
  }

  static String? name(String? value, {String fieldName = 'full name'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your $fieldName';
    if (v.length < 2) return '$fieldName looks too short';
    return null;
  }

  /// Task titles: required, at least 3 characters.
  static String? taskTitle(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter a task title';
    if (v.length < 3) return 'Title looks too short (min. 3 characters)';
    return null;
  }

  /// Builds a validator that checks equality against a live value
  /// (e.g. confirm-password vs the password controller's text).
  static String? Function(String?) matches(String Function() original) {
    return (value) {
      final v = value ?? '';
      if (v.isEmpty) return 'Please confirm your password';
      return v == original() ? null : 'Passwords do not match';
    };
  }
}
