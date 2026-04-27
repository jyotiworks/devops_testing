class Validators {
  static String? required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? email(String? value) {
    final requiredMessage = required(value, 'Email');
    if (requiredMessage != null) {
      return requiredMessage;
    }

    const pattern = r'^[^@]+@[^@]+\.[^@]+$';
    if (!RegExp(pattern).hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? phone(String? value) {
    final requiredMessage = required(value, 'Phone number');
    if (requiredMessage != null) {
      return requiredMessage;
    }

    final digits = value!.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      return 'Phone number must have at least 10 digits';
    }
    return null;
  }

  static String? password(String? value) {
    final requiredMessage = required(value, 'Password');
    if (requiredMessage != null) {
      return requiredMessage;
    }

    if (value!.trim().length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  static String? match(String? value, String? other, String label) {
    if (value != other) {
      return '$label does not match';
    }
    return null;
  }
}
