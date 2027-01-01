import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/features/auth/account_page.dart';
import 'package:upsi_campus_navigation/features/auth/account_service.dart';

// Simulated responses from the account service; no real user or network.
class _TestAccount extends AccountService {
  User? _user;
  int registrations = 0;
  int logins = 0;
  @override
  bool get configured => true;
  @override
  User? get user => _user;
  @override
  Future<bool> register(String email, String password) async {
    registrations++;
    return false;
  }

  @override
  Future<void> signIn(String email, String password) async {
    logins++;
    if (password == 'wrong-password') {
      throw const AuthException('Invalid login credentials');
    }
    _user = User(
      id: 'test-id',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2027-01-01T00:00:00Z',
      email: email,
    );
  }

  @override
  Future<void> signOut() async => _user = null;
}

void main() {
  testWidgets('Register validates confirmation, then sign in and log out', (
    tester,
  ) async {
    final account = _TestAccount();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AccountPage(account: account),
                  ),
                ),
                child: const Text('Open account'),
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await press(find.text('Open account'));
    await press(find.text('New here? Register'));
    await tester.enterText(field('Email'), 'student@example.com');
    await tester.enterText(field('Password'), 'valid-password');
    await tester.enterText(field('Confirm password'), 'different');
    await press(find.widgetWithText(FilledButton, 'Register'));
    expect(account.registrations, 0);
    expect(find.text('Passwords do not match'), findsOneWidget);
    await tester.enterText(field('Confirm password'), 'valid-password');
    await press(find.widgetWithText(FilledButton, 'Register'));
    expect(account.registrations, 1);
    expect(find.textContaining('Check your email'), findsOneWidget);
    await tester.enterText(field('Password'), 'wrong-password');
    await press(find.widgetWithText(FilledButton, 'Log in'));
    expect(find.text('Invalid login credentials'), findsOneWidget);
    expect(account.user, isNull);
    await tester.enterText(field('Password'), 'valid-password');
    await press(find.widgetWithText(FilledButton, 'Log in'));
    expect(account.user?.email, 'student@example.com');
    await press(find.text('Open account'));
    expect(find.text('Your account'), findsOneWidget);
    await press(find.text('Log out'));
    expect(account.user, isNull);
    expect(tester.takeException(), isNull);
  });
}
