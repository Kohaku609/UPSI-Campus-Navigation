import 'dart:convert';

import 'package:http/http.dart' as http;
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
  }
}
