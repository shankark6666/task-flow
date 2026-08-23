/// Client-side form validation.
///
/// Pure functions returning either an error message or null, which is the
/// contract Flutter's `TextFormField.validator` already speaks. They live here
/// rather than inside widgets so the rules are unit-testable and identical on
/// every form — and so the server-side rules in the mock backend have a
/// counterpart to agree with.
class Validators {
  const Validators._();

  static final _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? email(String? value) {
    final missing = required(value, field: 'Email');
    if (missing != null) return missing;
    if (!_emailPattern.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Login only checks that something was typed: telling a signing-in user
  /// their password is too short leaks the rule and helps nobody.
  static String? loginPassword(String? value) =>
      required(value, field: 'Password');

  /// Registration states the rule up front instead of failing on submit.
  static String? newPassword(String? value) {
    final missing = required(value, field: 'Password');
    if (missing != null) return missing;
    if (value!.length < 8) return 'Password must be at least 8 characters';
    if (!value.contains(RegExp(r'[A-Za-z]')) ||
        !value.contains(RegExp(r'[0-9]'))) {
      return 'Use at least one letter and one number';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final missing = required(value, field: 'Confirm password');
    if (missing != null) return missing;
    if (value != original) return 'Passwords do not match';
    return null;
  }

  static String? minLength(String? value, int length, {String field = 'This field'}) {
    final missing = required(value, field: field);
    if (missing != null) return missing;
    if (value!.trim().length < length) {
      return '$field must be at least $length characters';
    }
    return null;
  }

  static String? maxLength(String? value, int length, {String field = 'This field'}) {
    if (value != null && value.trim().length > length) {
      return '$field must be $length characters or fewer';
    }
    return null;
  }

  static String? fullName(String? value) =>
      minLength(value, 2, field: 'Name');

  static String? projectName(String? value) =>
      minLength(value, 3, field: 'Project name') ??
      maxLength(value, 60, field: 'Project name');

  static String? taskTitle(String? value) =>
      minLength(value, 3, field: 'Title') ?? maxLength(value, 120, field: 'Title');

  static String? description(String? value) =>
      minLength(value, 1, field: 'Description') ??
      maxLength(value, 500, field: 'Description');
}
