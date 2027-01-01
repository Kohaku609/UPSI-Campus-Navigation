import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../../core/meta_footer.dart';
import '../admin/admin_inbox_page.dart';
import '../feedback/feedback_service.dart';
import 'account_service.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, required this.account});

  final AccountService account;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _message;
  bool _error = false;
  String? _adminUserId;
  Future<bool>? _adminCheck;

  Future<bool> _adminFor(User user) {
    if (_adminUserId != user.id || _adminCheck == null) {
      _adminUserId = user.id;
      _adminCheck = widget.account.isAdmin();
    }
    return _adminCheck!;
  }

  Future<void> _openAdmin() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            AdminInboxPage(service: FeedbackService(widget.account)),
      ),
    );
  }

  Future<void> _google() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = false;
      _message = null;
    });
    try {
      await widget.account.signInWithGoogle();
      if (mounted) {
        _message = 'Complete Google sign-in in your browser, then return here.';
      }
    } on AuthException catch (error) {
      if (mounted) {
        _error = true;
        _message = error.message;
      }
    } catch (_) {
      if (mounted) {
        _error = true;
        _message = 'Could not connect to Google sign-in. Try again.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _setMode(bool register) {
    setState(() {
      _register = register;
      _confirmation.clear();
      _message = null;
      _error = false;
      _hidePassword = true;
    });
  }

  Future<void> _submit() async {
    if (_busy ||
        !widget.account.configured ||
        !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
      _error = false;
    });
    try {
      final email = _email.text.trim();
      if (_register) {
        final signedIn = await widget.account.register(email, _password.text);
        if (!mounted) return;
        if (!signedIn) {
          _setMode(false);
          _message = 'Check your email to confirm your account, then log in.';
        }
      } else {
        await widget.account.signIn(email, _password.text);
      }
      if (!mounted) return;
      _password.clear();
      _confirmation.clear();
      TextInput.finishAutofillContext(shouldSave: false);
      final signedInUser = widget.account.user;
      if (signedInUser != null) {
        var admin = false;
        try {
          admin = await _adminFor(
            signedInUser,
          ).timeout(const Duration(seconds: 5));
        } catch (_) {
          // The account page can retry the role check later.
        }
        if (!mounted) return;
        if (admin) {
          await _openAdmin();
        } else {
          Navigator.pop(context, true);
        }
      }
    } on AuthException catch (error) {
      if (mounted) {
        _error = true;
        _message = error.message;
      }
    } catch (_) {
      if (mounted) {
        _error = true;
        _message = 'Could not connect to the account service. Try again.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    setState(() {
      _busy = true;
      _message = null;
      _error = false;
    });
    try {
      await widget.account.signOut();
      if (mounted) {
        Navigator.pop(context, false);
      }
    } catch (_) {
      if (mounted) {
        _error = true;
        _message = 'Could not sign out. Check your connection and try again.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      backgroundColor: AppTheme.mist,
      bottomNavigationBar: const SafeArea(
        top: false,
        child: MetaFooter(compact: true),
      ),
      body: SafeArea(
        child: StreamBuilder<AuthState>(
          stream: widget.account.changes,
          builder: (context, snapshot) {
            final user = widget.account.user;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.ice,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Icon(
                            user != null
                                ? Icons.person_rounded
                                : Icons.lock_outline_rounded,
                            size: 32,
                            color: AppTheme.blue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        user != null
                            ? 'Your account'
                            : _register
                            ? 'Create an account'
                            : 'Welcome back',
                        style: AppTheme.heading.copyWith(fontSize: 27),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user != null
                            ? user.email ?? 'Signed in'
                            : 'UPSI Campus Navigation',
                        style: AppTheme.supporting,
                      ),
                      const SizedBox(height: 24),
                      if (user != null) ...[
                        FutureBuilder<bool>(
                          future: _adminFor(user),
                          builder: (context, role) {
                            if (role.data == true) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: FilledButton.icon(
                                  onPressed: _busy ? null : _openAdmin,
                                  icon: const Icon(
                                    Icons.admin_panel_settings_outlined,
                                  ),
                                  label: const Text('Admin dashboard'),
                                ),
                              );
                            }
                            if (role.hasError) {
                              return TextButton(
                                onPressed: () =>
                                    setState(() => _adminCheck = null),
                                child: const Text('Retry account permissions'),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                        FilledButton.icon(
                          onPressed: _busy
                              ? null
                              : () => Navigator.pop(context, true),
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('Continue to campus'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _logout,
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Log out'),
                        ),
                      ] else ...[
                        if (!widget.account.configured)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.ice,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Text(
                              'Account service is not connected yet. You can explore the campus as a guest.',
                              style: AppTheme.supporting,
                            ),
                          ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: widget.account.configured && !_busy
                              ? _google
                              : null,
                          icon: const Icon(Icons.account_circle_outlined),
                          label: const Text('Continue with Google'),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: Text(
                                'or use email',
                                style: AppTheme.supporting.copyWith(
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AutofillGroup(
                          onDisposeAction: AutofillContextAction.cancel,
                          child: Form(
                            key: _form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _email,
                                  enabled: widget.account.configured && !_busy,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  autocorrect: false,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.email_outlined),
                                  ),
                                  validator: (value) {
                                    final email = value?.trim() ?? '';
                                    return RegExp(
                                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                        ).hasMatch(email)
                                        ? null
                                        : 'Enter a valid email address';
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _password,
                                  enabled: widget.account.configured && !_busy,
                                  obscureText: _hidePassword,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  autofillHints: [
                                    _register
                                        ? AutofillHints.newPassword
                                        : AutofillHints.password,
                                  ],
                                  decoration: InputDecoration(
                                    labelText: 'Password',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      tooltip: _hidePassword
                                          ? 'Show password'
                                          : 'Hide password',
                                      onPressed: () => setState(
                                        () => _hidePassword = !_hidePassword,
                                      ),
                                      icon: Icon(
                                        _hidePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Enter your password';
                                    }
                                    if (_register && value.length < 8) {
                                      return 'Use at least 8 characters';
                                    }
                                    return null;
                                  },
                                ),
                                if (_register) ...[
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _confirmation,
                                    enabled:
                                        widget.account.configured && !_busy,
                                    obscureText: _hidePassword,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    decoration: const InputDecoration(
                                      labelText: 'Confirm password',
                                      prefixIcon: Icon(Icons.lock_outline),
                                    ),
                                    validator: (value) =>
                                        value == _password.text
                                        ? null
                                        : 'Passwords do not match',
                                  ),
                                ],
                                const SizedBox(height: 20),
                                FilledButton(
                                  onPressed: widget.account.configured && !_busy
                                      ? _submit
                                      : null,
                                  child: Text(
                                    _register ? 'Register' : 'Log in',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _busy ? null : () => _setMode(!_register),
                          child: Text(
                            _register
                                ? 'Already have an account? Log in'
                                : 'New here? Register',
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => Navigator.pop(context, true),
                          child: const Text('Continue as guest'),
                        ),
                      ],
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.only(top: 18),
                          child: LinearProgressIndicator(),
                        ),
                      if (_message != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            _message!,
                            style: AppTheme.supporting.copyWith(
                              color: _error
                                  ? Colors.red.shade700
                                  : AppTheme.green,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
