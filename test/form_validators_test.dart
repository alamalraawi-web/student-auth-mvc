import 'package:flutter_test/flutter_test.dart';
import 'package:student_auth_mvc/utils/form_validators.dart';

void main() {
  group('identifier', () {
    test('requires a nonempty value and at least five digits', () {
      expect(FormValidators.identifier(null), isNotNull);
      expect(FormValidators.identifier('   '), isNotNull);
      expect(FormValidators.identifier('1234'), isNotNull);
      expect(FormValidators.identifier('12345'), isNull);
      expect(FormValidators.identifier(' 202600001 '), isNull);
    });

    test('accepts a valid email or digits, not arbitrary text', () {
      expect(FormValidators.identifier('student@example.com'), isNull);
      expect(FormValidators.identifier('student'), isNotNull);
      expect(FormValidators.identifier('student@'), isNotNull);
      expect(FormValidators.identifier('12a45'), isNotNull);
      expect(FormValidators.identifier('123 45'), isNotNull);
    });
  });

  group('full name', () {
    test('trims surrounding whitespace and requires three characters', () {
      expect(FormValidators.fullName(null), isNotNull);
      expect(FormValidators.fullName('  '), isNotNull);
      expect(FormValidators.fullName('  علي  '), isNull);
      expect(FormValidators.fullName('  عب  '), isNotNull);
    });
  });

  group('academic ID', () {
    test('accepts only nine or ten ASCII digits', () {
      expect(FormValidators.academicId(null), isNotNull);
      expect(FormValidators.academicId('12345678'), isNotNull);
      expect(FormValidators.academicId('123456789'), isNull);
      expect(FormValidators.academicId('0123456789'), isNull);
      expect(FormValidators.academicId('12345678901'), isNotNull);
      expect(FormValidators.academicId('12345678A'), isNotNull);
      expect(FormValidators.academicId('123 56789'), isNotNull);
      expect(FormValidators.academicId('١٢٣٤٥٦٧٨٩'), isNotNull);
    });
  });

  group('email', () {
    test('accepts ordinary university emails and subdomains', () {
      for (final value in [
        'student@example.com',
        'first.last+course@students.example.edu',
        '  STUDENT@EXAMPLE.EDU  ',
        'student@my-university.edu',
      ]) {
        expect(FormValidators.email(value), isNull, reason: value);
      }
    });

    test('rejects malformed addresses without requiring a specific domain', () {
      for (final value in [
        '',
        'student',
        'student@',
        '@example.com',
        'student@example',
        'student @example.edu',
        'student@@example.edu',
        '.student@example.edu',
        'student.@example.edu',
        'first..last@example.edu',
        'student@-example.edu',
        'student@example..edu',
      ]) {
        expect(FormValidators.email(value), isNotNull, reason: value);
      }
      expect(FormValidators.email(null), isNotNull);
    });
  });

  group('passwords', () {
    test('login has its own six-character minimum', () {
      expect(FormValidators.loginPassword(null), isNotNull);
      expect(FormValidators.loginPassword(''), isNotNull);
      expect(FormValidators.loginPassword('12345'), isNotNull);
      expect(FormValidators.loginPassword('123456'), isNull);
      expect(FormValidators.loginPassword('abcdef'), isNull);
    });

    test('registration requires eight characters, a digit, and a capital', () {
      expect(FormValidators.strongPassword(null), isNotNull);
      expect(FormValidators.strongPassword('Abcdef1'), isNotNull);
      expect(FormValidators.strongPassword('Abcdef12'), isNull);
      expect(FormValidators.strongPassword('ABCDEFG1'), isNull);
      expect(FormValidators.strongPassword('abcdefgh1'), isNotNull);
      expect(FormValidators.strongPassword('Abcdefgh'), isNotNull);
      expect(FormValidators.strongPassword('12345678'), isNotNull);
    });

    test('passwords are not trimmed and confirmation is exact', () {
      expect(FormValidators.strongPassword(' Abcdef1'), isNull);
      expect(FormValidators.confirmPassword(null, 'Student123'), isNotNull);
      expect(FormValidators.confirmPassword('', 'Student123'), isNotNull);
      expect(
        FormValidators.confirmPassword('Student123', 'Student123'),
        isNull,
      );
      expect(
        FormValidators.confirmPassword('student123', 'Student123'),
        isNotNull,
      );
      expect(
        FormValidators.confirmPassword('Student123 ', 'Student123'),
        isNotNull,
      );
      expect(
        FormValidators.confirmPassword(' Student123 ', ' Student123 '),
        isNull,
      );
    });
  });

  group('OTP and terms', () {
    test('OTP requires exactly six ASCII digits', () {
      expect(FormValidators.otp(null), isNotNull);
      expect(FormValidators.otp(''), isNotNull);
      expect(FormValidators.otp('12345'), isNotNull);
      expect(FormValidators.otp('1234567'), isNotNull);
      expect(FormValidators.otp('12345A'), isNotNull);
      expect(FormValidators.otp('12 456'), isNotNull);
      expect(FormValidators.otp('١٢٣٤٥٦'), isNotNull);
      expect(FormValidators.otp('000001'), isNull);
      expect(FormValidators.otp(' 123456 '), isNull);
    });

    test('terms must explicitly be accepted', () {
      expect(FormValidators.acceptedTerms(null), isNotNull);
      expect(FormValidators.acceptedTerms(false), isNotNull);
      expect(FormValidators.acceptedTerms(true), isNull);
    });
  });
}
