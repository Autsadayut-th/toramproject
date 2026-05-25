import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/auth/firebase_auth_service.dart';
import 'package:toramonline/login_builds_page/services/login_form_service.dart';

void main() {
  group('LoginFormService.validateEmail', () {
    test('returns error for null', () {
      expect(LoginFormService.validateEmail(null), isNotNull);
    });

    test('returns error for empty string', () {
      expect(LoginFormService.validateEmail(''), isNotNull);
    });

    test('returns error for whitespace only', () {
      expect(LoginFormService.validateEmail('   '), isNotNull);
    });

    test('returns error for invalid email', () {
      expect(LoginFormService.validateEmail('notanemail'), isNotNull);
      expect(LoginFormService.validateEmail('missing@domain'), isNotNull);
      expect(LoginFormService.validateEmail('@missing.user'), isNotNull);
    });

    test('returns null for valid email', () {
      expect(LoginFormService.validateEmail('user@example.com'), isNull);
      expect(LoginFormService.validateEmail('test@test.co.th'), isNull);
    });

    test('trims whitespace before validation', () {
      expect(LoginFormService.validateEmail('  user@test.com  '), isNull);
    });
  });

  group('LoginFormService.validatePassword', () {
    test('returns error for null', () {
      expect(LoginFormService.validatePassword(null), isNotNull);
    });

    test('returns error for empty string', () {
      expect(LoginFormService.validatePassword(''), isNotNull);
    });

    test('returns error for short password', () {
      expect(LoginFormService.validatePassword('abc'), isNotNull);
      expect(LoginFormService.validatePassword('1234567'), isNotNull);
    });

    test('returns null for 8+ character password', () {
      expect(LoginFormService.validatePassword('12345678'), isNull);
      expect(LoginFormService.validatePassword('a very long password'), isNull);
    });
  });

  group('LoginFormService.messageColorFor', () {
    test('returns success color for successful result', () {
      const result = AuthResult(success: true, message: 'ok');
      final color = LoginFormService.messageColorFor(result);
      expect(color, LoginFormService.successMessageColor);
    });

    test('returns error color for failed result', () {
      const result = AuthResult(success: false, message: 'fail');
      final color = LoginFormService.messageColorFor(result);
      expect(color, LoginFormService.errorMessageColor);
    });
  });
}
