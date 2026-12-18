import 'package:flutter/widgets.dart';

/// Centralized form-field validation helpers.
///
/// Every validator returns `null` when valid, or a user-facing error message
/// when invalid, matching Flutter's [FormFieldValidator] signature.
abstract final class Validator {
  static final RegExp _emailRegex = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$",
  );

  static final RegExp _uppercaseRegex = RegExp(r'[A-Z]');
  static final RegExp _lowercaseRegex = RegExp(r'[a-z]');
  static final RegExp _digitRegex = RegExp(r'[0-9]');
  static final RegExp _specialCharRegex = RegExp(
    r"""[!@#$%^&*(),.?":{}|<>_\-\\/\[\]=+;~'`]""",
  );
  static final RegExp _aadhaarRegex = RegExp(r'^\d{12}$');
  static final RegExp _digitsOnlyRegex = RegExp(r'^\d+$');
  static final RegExp _nameRegex = RegExp(r"^[a-zA-Z\s'-]+$");
  static final RegExp _integerRegex = RegExp(r'^-?\d+$');
  static final RegExp _decimalRegex = RegExp(r'^-?\d+(\.\d+)?$');

  /// Validates that [value] is not null or whitespace-only.
  static String? isEmpty(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }

  /// Validates an email address.
  ///
  /// When [required] is `false`, an empty value passes validation.
  static String? isEmail(String? value, {bool required = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Email is required.' : null;
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Validates a password against length and character-class rules.
  ///
  /// By default, enforces non-empty input, at least 8 characters, at least one
  /// uppercase letter, one lowercase letter, one digit, and one special
  /// character.
  static String? isPassword(
    String? value, {
    int minLength = 8,
    bool requireUppercase = true,
    bool requireLowercase = true,
    bool requireDigit = true,
    bool requireSpecialChar = true,
  }) {
    if (value == null || value.trim().isEmpty) {
      return 'Password is required.';
    }
    if (value.length < minLength) {
      return 'Password must be at least $minLength characters.';
    }
    if (requireUppercase && !_uppercaseRegex.hasMatch(value)) {
      return 'Password must contain at least one uppercase letter.';
    }
    if (requireLowercase && !_lowercaseRegex.hasMatch(value)) {
      return 'Password must contain at least one lowercase letter.';
    }
    if (requireDigit && !_digitRegex.hasMatch(value)) {
      return 'Password must contain at least one number.';
    }
    if (requireSpecialChar && !_specialCharRegex.hasMatch(value)) {
      return 'Password must contain at least one special character.';
    }
    return null;
  }

  /// Validates a phone number by counting digits after stripping formatting.
  ///
  /// When [required] is `false`, an empty value passes validation.
  static String? isPhone(
    String? value, {
    int minDigits = 10,
    int maxDigits = 15,
    bool required = true,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Phone number is required.' : null;
    }
    final digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < minDigits || digitsOnly.length > maxDigits) {
      return 'Please enter a valid phone number ($minDigits-$maxDigits digits).';
    }
    return null;
  }

  /// Validates that [value] represents an integer or decimal number.
  ///
  /// When [required] is `false`, an empty value passes validation.
  /// When [exactLength] is provided, the trimmed input must have that length.
  static String? isNumeric(
    String? value, {
    bool allowDecimal = false,
    bool required = true,
    int? exactLength,
    String fieldName = 'This field',
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? '$fieldName is required.' : null;
    }
    final pattern = allowDecimal ? _decimalRegex : _integerRegex;
    if (!pattern.hasMatch(trimmed)) {
      return allowDecimal
          ? '$fieldName must be a valid number.'
          : '$fieldName must be a valid whole number.';
    }
    if (exactLength != null && trimmed.length != exactLength) {
      return '$fieldName must be $exactLength digits.';
    }
    return null;
  }

  /// Validates a person's name for length and allowed characters.
  ///
  /// When [required] is `false`, an empty value passes validation.
  static String? isName(
    String? value, {
    int minLength = 2,
    int maxLength = 50,
    bool required = true,
    String fieldName = 'Name',
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? '$fieldName is required.' : null;
    }
    if (trimmed.length < minLength) {
      return '$fieldName must be at least $minLength characters.';
    }
    if (trimmed.length > maxLength) {
      return '$fieldName must not exceed $maxLength characters.';
    }
    if (!_nameRegex.hasMatch(trimmed)) {
      return '$fieldName contains invalid characters.';
    }
    return null;
  }

  /// Validates a 12-digit Indian Aadhaar number.
  ///
  /// When [required] is `true` (default), empty or whitespace-only input is
  /// rejected. Spaces between digit groups are stripped before checking length.
  static String? isAadhaar(String? value, {bool required = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Aadhaar number is required.' : null;
    }
    final digits = trimmed.replaceAll(RegExp(r'\s+'), '');
    if (!RegExp(r'^\d+$').hasMatch(digits)) {
      return 'Aadhaar number must contain digits only.';
    }
    if (!_aadhaarRegex.hasMatch(digits)) {
      return 'Aadhaar number must be 12 digits.';
    }
    return null;
  }

  /// Validates a numeric one-time passcode (OTP) of [length] digits.
  static String? isOtp(String? value, {int length = 6}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'OTP is required.';
    }
    if (!_digitsOnlyRegex.hasMatch(trimmed)) {
      return 'OTP must contain digits only.';
    }
    if (trimmed.length != length) {
      return 'OTP must be $length digits.';
    }
    return null;
  }

  /// Validates that [value] is non-empty and matches [originalPassword].
  static String? isConfirmPassword(String? value, String? originalPassword) {
    if (value == null || value.trim().isEmpty) {
      return 'Confirm password is required.';
    }
    if (value != originalPassword) {
      return 'Passwords do not match.';
    }
    return null;
  }

  /// Runs multiple [validators] in order and returns the first failure.
  static FormFieldValidator<String> combine(
    List<FormFieldValidator<String>> validators,
  ) {
    return (String? value) {
      for (final validator in validators) {
        final error = validator(value);
        if (error != null) return error;
      }
      return null;
    };
  }
}
