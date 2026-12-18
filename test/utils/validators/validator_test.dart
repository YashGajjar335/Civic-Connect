import 'package:civic_connect/utils/validators/validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validator.isEmpty', () {
    test('returns error for null or whitespace-only values', () {
      expect(Validator.isEmpty(null), 'This field is required.');
      expect(
        Validator.isEmpty('   ', fieldName: 'Title'),
        'Title is required.',
      );
    });

    test('returns null for non-empty values', () {
      expect(Validator.isEmpty('Hello'), isNull);
    });
  });

  group('Validator.isEmail', () {
    test('validates required and format rules', () {
      expect(Validator.isEmail(''), 'Email is required.');
      expect(Validator.isEmail('', required: false), isNull);
      expect(Validator.isEmail('invalid-email'), isNotNull);
      expect(Validator.isEmail('user@example.com'), isNull);
    });
  });

  group('Validator.isPassword', () {
    test(
      'enforces non-empty, min 8 length, uppercase, lowercase, digit, and special char',
      () {
        expect(Validator.isPassword(null), 'Password is required.');
        expect(Validator.isPassword('   '), 'Password is required.');
        expect(Validator.isPassword('Ab1!'), isNotNull);
        expect(Validator.isPassword('password1!'), isNotNull);
        expect(Validator.isPassword('PASSWORD1!'), isNotNull);
        expect(Validator.isPassword('Password!'), isNotNull);
        expect(Validator.isPassword('Password1'), isNotNull);
        expect(Validator.isPassword('Password1!'), isNull);
        expect(
          Validator.isPassword('Password1', requireSpecialChar: false),
          isNull,
        );
      },
    );
  });

  group('Validator.isAadhaar', () {
    test('enforces required 12-digit Aadhaar format', () {
      expect(Validator.isAadhaar(null), 'Aadhaar number is required.');
      expect(Validator.isAadhaar('   '), 'Aadhaar number is required.');
      expect(Validator.isAadhaar('', required: false), isNull);
      expect(
        Validator.isAadhaar('12345678901'),
        'Aadhaar number must be 12 digits.',
      );
      expect(
        Validator.isAadhaar('12345678901a'),
        'Aadhaar number must contain digits only.',
      );
      expect(Validator.isAadhaar('234567890123'), isNull);
      expect(Validator.isAadhaar('2345 6789 0123'), isNull);
    });
  });

  group('Validator.isPhone', () {
    test('strips formatting and validates digit range', () {
      expect(Validator.isPhone(''), 'Phone number is required.');
      expect(Validator.isPhone('', required: false), isNull);
      expect(Validator.isPhone('12345'), isNotNull);
      expect(Validator.isPhone('+1 (555) 123-4567'), isNull);
    });
  });

  group('Validator.isNumeric', () {
    test('validates integer, decimal, and exactLength modes', () {
      expect(Validator.isNumeric(''), isNotNull);
      expect(Validator.isNumeric('', required: false), isNull);
      expect(Validator.isNumeric('42'), isNull);
      expect(Validator.isNumeric('42.5'), isNotNull);
      expect(Validator.isNumeric('42.5', allowDecimal: true), isNull);
      expect(Validator.isNumeric('abc', allowDecimal: true), isNotNull);
      expect(Validator.isNumeric('12345', exactLength: 12), isNotNull);
      expect(Validator.isNumeric('999999999999', exactLength: 12), isNull);
    });
  });

  group('Validator.isName', () {
    test('validates length and allowed characters', () {
      expect(Validator.isName(''), 'Name is required.');
      expect(Validator.isName('A'), isNotNull);
      expect(Validator.isName('Jane123'), isNotNull);
      expect(Validator.isName("O'Connor-Smith"), isNull);
    });
  });

  group('Validator.isOtp', () {
    test('enforces required 6-digit OTP format', () {
      expect(Validator.isOtp(null), 'OTP is required.');
      expect(Validator.isOtp('   '), 'OTP is required.');
      expect(Validator.isOtp('12345'), 'OTP must be 6 digits.');
      expect(Validator.isOtp('12345a'), 'OTP must contain digits only.');
      expect(Validator.isOtp('123456'), isNull);
    });
  });

  group('Validator.isConfirmPassword', () {
    test('verifies required non-empty and matching passwords', () {
      expect(
        Validator.isConfirmPassword('', 'Secret123!'),
        'Confirm password is required.',
      );
      expect(
        Validator.isConfirmPassword('   ', 'Secret123!'),
        'Confirm password is required.',
      );
      expect(
        Validator.isConfirmPassword('Different1!', 'Secret123!'),
        'Passwords do not match.',
      );
      expect(Validator.isConfirmPassword('Secret123!', 'Secret123!'), isNull);
    });
  });
}
