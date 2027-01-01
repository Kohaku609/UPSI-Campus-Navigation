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
    final result = await client!.auth.signUp(email: email, password: password);
    return result.session != null;
  }

  Future<void> signOut() async {
    await client!.auth.signOut(scope: SignOutScope.local);
  }
}
