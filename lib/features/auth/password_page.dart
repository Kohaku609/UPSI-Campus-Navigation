import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../../core/meta_footer.dart';
import 'account_service.dart';
import 'forgot_password_page.dart';

/// Changes a signed-in user's password or completes a verified recovery link.
class PasswordPage extends StatefulWidget {
  const PasswordPage({
    super.key,
    required this.account,
    this.recoveryUserId,
    this.onRecoveryFinished,
  }) : assert(recoveryUserId == null || onRecoveryFinished != null);

  final AccountService account;
  final String? recoveryUserId;
  final VoidCallback? onRecoveryFinished;

  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  late final String? _originalUserId;
  bool _busy = false;
  bool _hide = true;
  bool _updated = false;
  String? _error;

  bool get _recovery => widget.recoveryUserId != null;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _leaveRecovery() async {
    if (widget.account.user?.id == widget.recoveryUserId) {
      await widget.account.signOut();
    }
    if (mounted) widget.onRecoveryFinished!();
  }

  Future<void> _cancelRecovery() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _leaveRecovery();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to sign out. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (!_recovery && widget.account.user?.id != _originalUserId) {
      setState(
        () => _error =
            'Your account session changed. Reopen this page to try again.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_recovery) {
        await widget.account.resetRecoveredPassword(
          _password.text,
          recoveryUserId: widget.recoveryUserId!,
        );
      } else {
        await widget.account.changePassword(_current.text, _password.text);
      }
      if (!mounted) return;
      _current.clear();
      _password.clear();
      _confirmation.clear();
      TextInput.finishAutofillContext(shouldSave: false);
      if (_recovery) {
        setState(() => _updated = true);
        await _leaveRecovery();
      } else {
        Navigator.pop(context, true);
      }
    } on AuthException catch (error) {
      if (mounted) {
        setState(
          () => _error = _updated
              ? 'Password updated. Please return to log in.'
              : error.message,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _updated
              ? 'Password updated. Please return to log in.'
              : 'Unable to update password. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _forgotCurrentPassword() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordPage(
          account: widget.account,
          initialEmail: widget.account.user?.email ?? '',
          lockEmail: true,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _originalUserId = widget.account.user?.id;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_recovery && !_busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(_recovery ? 'Reset password' : 'Change password'),
        automaticallyImplyLeading: !_recovery,
      ),
      backgroundColor: AppTheme.mist,
      bottomNavigationBar: const SafeArea(
        top: false,
        child: MetaFooter(compact: true),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: const [AppTheme.shadow],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CircleAvatar(
                      radius: 32,
                      backgroundColor: AppTheme.ice,
                      foregroundColor: AppTheme.blue,
                      child: Icon(Icons.lock_outline_rounded, size: 32),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _updated ? 'Password updated' : 'Choose a new password',
                      textAlign: TextAlign.center,
                      style: AppTheme.heading.copyWith(fontSize: 24),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _updated
                          ? 'Log in again using your new password.'
                          : 'Use at least 8 characters for your new password.',
                      textAlign: TextAlign.center,
                      style: AppTheme.supporting,
                    ),
                    if (_recovery && widget.account.user?.email != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        widget.account.user!.email!,
                        textAlign: TextAlign.center,
                        style: AppTheme.supporting,
                      ),
                    ],
                    const SizedBox(height: 22),
                    if (!_updated)
                      AutofillGroup(
                        onDisposeAction: AutofillContextAction.cancel,
                        child: Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!_recovery) ...[
                                TextFormField(
                                  controller: _current,
                                  enabled: !_busy,
                                  obscureText: _hide,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  autofillHints: const [AutofillHints.password],
                                  decoration: const InputDecoration(
                                    labelText: 'Current password',
                                    prefixIcon: Icon(
                                      Icons.lock_outline_rounded,
                                    ),
                                  ),
                                  validator: (value) =>
                                      value == null || value.isEmpty
                                      ? 'Enter your current password'
                                      : null,
                                ),
                                const SizedBox(height: 14),
                              ],
                              TextFormField(
                                controller: _password,
                                enabled: !_busy,
                                obscureText: _hide,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                                decoration: InputDecoration(
                                  labelText: 'New password',
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: _hide
                                        ? 'Show passwords'
                                        : 'Hide passwords',
                                    onPressed: () =>
                                        setState(() => _hide = !_hide),
                                    icon: Icon(
                                      _hide
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.length < 8) {
                                    return 'Use at least 8 characters';
                                  }
                                  if (!_recovery && value == _current.text) {
                                    return 'Choose a different password';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _confirmation,
                                enabled: !_busy,
                                obscureText: _hide,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Confirm new password',
                                  prefixIcon: Icon(Icons.lock_outline_rounded),
                                ),
                                validator: (value) => value == _password.text
                                    ? null
                                    : 'Passwords do not match',
                              ),
                              const SizedBox(height: 20),
                              FilledButton(
                                onPressed: _busy ? null : _submit,
                                child: Text(
                                  _recovery
                                      ? 'Reset password'
                                      : 'Change password',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_recovery)
                      TextButton(
                        onPressed: _busy ? null : _cancelRecovery,
                        child: Text(
                          _updated
                              ? 'Return to log in'
                              : 'Cancel and return to log in',
                        ),
                      )
                    else
                      TextButton(
                        onPressed: _busy ? null : _forgotCurrentPassword,
                        child: const Text('Forgot current password?'),
                      ),
                    if (_busy) const LinearProgressIndicator(),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
