import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/account_page/services/account_form_service.dart';
import 'package:toramonline/auth/firebase_auth_service.dart';

void main() {
  group('AccountFormService.validateEmail', () {
    test('returns error for null', () {
      expect(AccountFormService.validateEmail(null), isNotNull);
    });

    test('returns error for empty string', () {
      expect(AccountFormService.validateEmail(''), isNotNull);
    });

    test('returns error for whitespace only', () {
      expect(AccountFormService.validateEmail('   '), isNotNull);
    });

    test('returns error for invalid email', () {
      expect(AccountFormService.validateEmail('notanemail'), isNotNull);
      expect(AccountFormService.validateEmail('missing@domain'), isNotNull);
    });

    test('returns null for valid email', () {
      expect(AccountFormService.validateEmail('user@example.com'), isNull);
      expect(AccountFormService.validateEmail('admin@test.co.th'), isNull);
    });

    test('trims whitespace before validation', () {
      expect(AccountFormService.validateEmail('  user@test.com  '), isNull);
    });
  });

  group('AccountFormService.messageColorFor', () {
    test('returns success color for successful result', () {
      const result = AuthResult(success: true, message: 'ok');
      final color = AccountFormService.messageColorFor(result);
      expect(color, AccountFormService.successMessageColor);
    });

    test('returns error color for failed result', () {
      const result = AuthResult(success: false, message: 'fail');
      final color = AccountFormService.messageColorFor(result);
      expect(color, AccountFormService.errorMessageColor);
    });
  });
}
