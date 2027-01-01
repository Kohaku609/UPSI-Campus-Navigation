import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_theme.dart';
import 'features/auth/account_service.dart';
import 'features/auth/password_page.dart';
import 'features/welcome/welcome_page.dart';

class CampusApp extends StatefulWidget {
  const CampusApp({super.key, this.account = const AccountService()});

  final AccountService account;

  @override
  State<CampusApp> createState() => _CampusAppState();
}

class _CampusAppState extends State<CampusApp> {
  final _navigator = GlobalKey<NavigatorState>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<AuthState>? _auth;
  bool _ready = false;
  String? _recoveryUserId;

  @override
  void initState() {
    super.initState();
    _ready = widget.account.client == null;
    _auth = widget.account.changes?.listen(_onAuth, onError: _onAuthError);
    if (!_ready) unawaited(_restoreRecovery());
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }

  Future<void> _restoreRecovery() async {
    try {
      final userId = await widget.account.pendingRecoveryUserId();
      if (mounted && userId != null && _recoveryUserId == null) {
        _openRecovery(userId);
      }
    } catch (_) {
      // Normal navigation is still available if local preferences fail.
    } finally {
      if (mounted) setState(() => _ready = true);
    }
  }

  void _onAuth(AuthState state) {
    final session = state.session;
    if (!mounted ||
        state.event != AuthChangeEvent.passwordRecovery ||
        session == null ||
        widget.account.user?.id != session.user.id) {
      return;
    }
    unawaited(
      widget.account.rememberRecovery(session).catchError((Object _) {}),
    );
    _openRecovery(session.user.id);
  }

  void _onAuthError(Object error) {
    if (!mounted || error is! AuthException) return;
    final message = error.message.toLowerCase();
    if (!message.contains('expired') &&
        !message.contains('verifier') &&
        !message.contains('flow state') &&
        !message.contains('invalid grant')) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _messenger.currentState?.showSnackBar(
          const SnackBar(
            content: Text(
              'This account link is invalid or expired. Request a new link on this device.',
            ),
          ),
        );
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _openRecovery(String userId) {
    if (_recoveryUserId == userId) return;
    setState(() => _recoveryUserId = userId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _recoveryUserId != userId) return;
      _navigator.currentState?.pushAndRemoveUntil<void>(
        MaterialPageRoute(
          builder: (_) => PasswordPage(
            account: widget.account,
            recoveryUserId: userId,
            onRecoveryFinished: _finishRecovery,
          ),
        ),
        (_) => false,
      );
    });
  }

  void _finishRecovery() {
    if (_recoveryUserId == null) return;
    setState(() => _recoveryUserId = null);
    _navigator.currentState?.pushAndRemoveUntil<void>(
      MaterialPageRoute(
        builder: (_) => WelcomePage(account: widget.account, openLogin: true),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UPSI Campus Navigation',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: _navigator,
      scaffoldMessengerKey: _messenger,
      home: _ready
          ? WelcomePage(account: widget.account)
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}
