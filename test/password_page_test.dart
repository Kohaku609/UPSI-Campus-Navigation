import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:upsi_campus_navigation/features/auth/account_service.dart';
import 'package:upsi_campus_navigation/features/auth/forgot_password_page.dart';
import 'package:upsi_campus_navigation/features/auth/password_page.dart';

class _Account extends AccountService {
  String userId = 'student';

  @override
  User? get user => signedOut
      ? null
      : User(
          id: userId,
          appMetadata: const {},
          userMetadata: const {},
          aud: 'authenticated',
          createdAt: '2027-01-01T00:00:00Z',
        );

  String? requestedEmail;
  String? recoveredUser;
  String? currentPassword;
  bool signedOut = false;

  @override
  bool get configured => true;

  @override
  Future<void> requestPasswordReset(String email) async {
    requestedEmail = email;
  }

  @override
  Future<void> changePassword(String current, String password) async {
    currentPassword = current;
  }

  @override
  Future<void> resetRecoveredPassword(
    String password, {
    required String recoveryUserId,
  }) async {
    recoveredUser = recoveryUserId;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
  }
}

void main() {
  testWidgets('Cancelling recovery preserves a different active session', (
    tester,
  ) async {
    final account = _Account()..userId = 'other-account';
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordPage(
          account: account,
          recoveryUserId: 'student',
          onRecoveryFinished: () => finished = true,
        ),
      ),
    );
    final cancel = find.text('Cancel and return to log in');
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(finished, isTrue);
    expect(account.signedOut, isFalse);
  });

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> press(WidgetTester tester, String label) async {
    final button = find.widgetWithText(FilledButton, label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('Forgot password validates email and prompts to check inbox', (
    tester,
  ) async {
    final account = _Account();
    await tester.pumpWidget(
      MaterialApp(home: ForgotPasswordPage(account: account)),
    );
    await press(tester, 'Send reset link');
    expect(account.requestedEmail, isNull);
    await tester.enterText(field('Email'), 'student@example.com');
    await press(tester, 'Send reset link');
    expect(account.requestedEmail, 'student@example.com');
    expect(find.text('Check your inbox'), findsOneWidget);
  });

  testWidgets('Recovery checks confirmation then signs out for fresh login', (
    tester,
  ) async {
    final account = _Account();
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordPage(
          account: account,
          recoveryUserId: 'student',
          onRecoveryFinished: () => finished = true,
        ),
      ),
    );
    expect(field('Current password'), findsNothing);
    await tester.enterText(field('New password'), 'new-password');
    await tester.enterText(field('Confirm new password'), 'different');
    await press(tester, 'Reset password');
    expect(account.recoveredUser, isNull);
    await tester.enterText(field('Confirm new password'), 'new-password');
    await press(tester, 'Reset password');
    expect(account.recoveredUser, 'student');
    expect(account.signedOut, isTrue);
    expect(finished, isTrue);
  });

  testWidgets('Profile password change requires current password', (
    tester,
  ) async {
    final account = _Account();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => PasswordPage(account: account),
                  ),
                ),
                child: const Text('Open password page'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open password page'));
    await tester.pumpAndSettle();
    await tester.enterText(field('New password'), 'new-password');
    await tester.enterText(field('Confirm new password'), 'new-password');
    await press(tester, 'Change password');
    expect(account.currentPassword, isNull);
    await tester.enterText(field('Current password'), 'old-password');
    await press(tester, 'Change password');
    expect(account.currentPassword, 'old-password');
    expect(find.text('Open password page'), findsOneWidget);
  });
}
