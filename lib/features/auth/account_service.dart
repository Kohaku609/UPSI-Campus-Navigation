import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Account operations use Supabase when build-time configuration is available.
class AccountService {
  const AccountService({this.client});

  final SupabaseClient? client;
  bool get configured => client != null;
  User? get user => client?.auth.currentSession?.user;
  Stream<AuthState>? get changes => client?.auth.onAuthStateChange;

  Future<void> signIn(String email, String password) async {
    await client!.auth.signInWithPassword(email: email, password: password);
  }

  Future<bool> register(String email, String password) async {
    final result = await client!.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: googleRedirect,
    );
    return result.session != null;
  }

  static const googleRedirect =
      'my.edu.upsi.campusnavigation://login-callback/';
  static const passwordResetRedirect = googleRedirect;
  static const _recoveryKey = 'upsi_pending_password_recovery';

  Future<void> requestPasswordReset(String email) async {
    if (client == null) {
      throw const AuthException('Account service is not connected.');
    }
    await client!.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: passwordResetRedirect,
    );
  }

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final signedIn = user;
    final email = signedIn?.email;
    if (client == null || signedIn == null || email == null) {
      throw const AuthException('Log in to change your password.');
    }
    // Verify the current credentials and establish a recent session before
    // updating the password, including projects requiring reauthentication.
    final verified = await client!.auth.signInWithPassword(
      email: email,
      password: currentPassword,
    );
    if (verified.user?.id != signedIn.id || user?.id != signedIn.id) {
      throw const AuthException('Your account session has changed.');
    }
    await client!.auth.updateUser(
      UserAttributes(password: newPassword, currentPassword: currentPassword),
    );
  }

  Future<void> resetRecoveredPassword(
    String password, {
    required String recoveryUserId,
  }) async {
    if (client == null || user?.id != recoveryUserId) {
      throw const AuthException('Open a new password reset link.');
    }
    await client!.auth.updateUser(UserAttributes(password: password));
  }

  String? _sessionId(Session? session) {
    if (session == null) return null;
    try {
      final payload = session.accessToken.split('.')[1];
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(payload))),
      );
      return claims['session_id'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> rememberRecovery(Session session) async {
    final id = _sessionId(session);
    if (id == null) return;
    await SharedPreferencesAsync().setString(_recoveryKey, id);
  }

  Future<String?> pendingRecoveryUserId() async {
    final session = client?.auth.currentSession;
    final sessionId = _sessionId(session);
    if (sessionId == null) return null;
    final savedId = await SharedPreferencesAsync().getString(_recoveryKey);
    return savedId == sessionId ? session?.user.id : null;
  }

  Future<bool> isAdmin() async {
    if (client == null || user == null) return false;
    return await client!.rpc('is_admin') == true;
  }

  Future<void> signInWithGoogle() async {
    if (client == null) {
      throw const AuthException('Account service is not connected.');
    }
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    final response = await http
        .get(Uri.parse('$url/auth/v1/settings'), headers: {'apikey': key})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw const AuthException('Unable to check Google sign-in. Try again.');
    }
    final settings = jsonDecode(response.body) as Map<String, dynamic>;
    if (settings['external']?['google'] != true) {
      throw const AuthException(
        'Google sign-in is awaiting provider setup. Use email or continue as a guest.',
      );
    }
    final launched = await client!.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: googleRedirect,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
    if (!launched) throw const AuthException('Unable to open Google sign-in.');
  }

  Future<void> signOut() async {
    await client!.auth.signOut(scope: SignOutScope.local);
    try {
      await SharedPreferencesAsync().remove(_recoveryKey);
    } catch (_) {
      // The authentication session has already been signed out.
    }
  }
}
