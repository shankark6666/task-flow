import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects an empty value', () {
      expect(Validators.email(''), 'Email is required');
      expect(Validators.email(null), 'Email is required');
    });

    test('rejects a malformed address', () {
      expect(Validators.email('ava'), 'Enter a valid email address');
      expect(Validators.email('ava@'), 'Enter a valid email address');
      expect(Validators.email('ava@nimbus'), 'Enter a valid email address');
    });

    test('accepts the fixture addresses, including whitespace around them', () {
      expect(Validators.email('ava.admin@nimbusdigital.test'), isNull);
      expect(Validators.email('  ava.admin@nimbusdigital.test  '), isNull);
    });
  });

  group('Validators.loginPassword', () {
    test('only checks presence — the rules belong on the sign-up form', () {
      expect(Validators.loginPassword(''), 'Password is required');
      expect(Validators.loginPassword('a'), isNull);
    });
  });

  group('Validators.newPassword', () {
    test('requires eight characters', () {
      expect(
        Validators.newPassword('Pass1'),
        'Password must be at least 8 characters',
      );
    });

    test('requires a letter and a number', () {
      expect(
        Validators.newPassword('password'),
        'Use at least one letter and one number',
      );
      expect(
        Validators.newPassword('12345678'),
        'Use at least one letter and one number',
      );
    });

    test('accepts the fixture password', () {
      expect(Validators.newPassword('Password123!'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('must match', () {
      expect(
        Validators.confirmPassword('Password123!', 'Password124!'),
        'Passwords do not match',
      );
      expect(Validators.confirmPassword('Password123!', 'Password123!'), isNull);
    });
  });

  group('field validators', () {
    test('project name has a floor and a ceiling', () {
      expect(
        Validators.projectName('Ab'),
        'Project name must be at least 3 characters',
      );
      expect(Validators.projectName('Website Relaunch'), isNull);
      expect(
        Validators.projectName('x' * 61),
        'Project name must be 60 characters or fewer',
      );
    });

    test('task title trims before measuring', () {
      expect(Validators.taskTitle('  a  '), 'Title must be at least 3 characters');
      expect(Validators.taskTitle('  SEO audit  '), isNull);
    });

    test('full name needs two characters', () {
      expect(Validators.fullName('A'), 'Name must be at least 2 characters');
      expect(Validators.fullName('Ava Thompson'), isNull);
    });
  });
}
