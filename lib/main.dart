import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app.dart';
import 'data/supabase_catalog.dart';
import 'features/auth/account_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  var account = const AccountService();
  if (url.isNotEmpty && key.isNotEmpty) {
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: key,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      account = AccountService(client: Supabase.instance.client);
      await SupabaseCatalog.load(Supabase.instance.client, url);
    } catch (_) {
      // Campus navigation remains available if account initialization fails.
    }
  }
  runApp(CampusApp(account: account));
}
