import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('friendlyAuthError', () {
    test('maps bad credentials to an actionable message', () {
      expect(
        friendlyAuthError(
          Exception('AuthApiException: Invalid login credentials'),
        ),
        contains('Email or password is incorrect'),
      );
    });

    test('tells the user to confirm their email', () {
      expect(
        friendlyAuthError(Exception('AuthApiException: Email not confirmed')),
        contains('not confirmed'),
      );
    });

    test('explains rejected email addresses', () {
      expect(
        friendlyAuthError(
          Exception(
            'AuthApiException: Email address "test@email.com" is invalid',
          ),
        ),
        contains('email address is not accepted'),
      );
    });

    test('keeps the raw message for unknown failures', () {
      const raw = 'Something unexpected happened';
      expect(friendlyAuthError(Exception(raw)), contains(raw));
    });
  });
}
