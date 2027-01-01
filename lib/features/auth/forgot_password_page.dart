import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/meta_footer.dart';
import 'account_service.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({
    super.key,
    required this.account,
    this.initialEmail = '',
    this.lockEmail = false,
  });

  final AccountService account;
  final String initialEmail;
  final bool lockEmail;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.account.requestPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Unable to send a reset email right now. Check your connection or try again later.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Forgot password')),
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
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: _sent ? AppTheme.mint : AppTheme.ice,
                      foregroundColor: _sent ? AppTheme.green : AppTheme.blue,
                      child: Icon(
                        _sent
                            ? Icons.mark_email_read_outlined
                            : Icons.lock_reset_rounded,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _sent ? 'Check your inbox' : 'Reset your password',
                      textAlign: TextAlign.center,
                      style: AppTheme.heading.copyWith(fontSize: 24),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _sent
                          ? 'If an account exists for this email, a password reset link will be sent. Check your inbox and spam folder. Open the link on this same device.'
                          : 'Enter the email linked to your account. We will send a secure link to set a new password.',
                      textAlign: TextAlign.center,
                      style: AppTheme.supporting,
                    ),
                    const SizedBox(height: 24),
                    if (!_sent) ...[
                      TextFormField(
                        controller: _email,
                        readOnly: widget.lockEmail,
                        enabled: !_sending,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.mail_outline_rounded),
                        ),
                        validator: (value) =>
                            RegExp(
                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                            ).hasMatch(value?.trim() ?? '')
                            ? null
                            : 'Enter a valid email address',
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _sending || !widget.account.configured
                            ? null
                            : _send,
                        child: const Text('Send reset link'),
                      ),
                    ] else ...[
                      Text(
                        _email.text.trim(),
                        textAlign: TextAlign.center,
                        style: AppTheme.heading,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Done'),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _sent = false),
                        child: const Text('Send another link'),
                      ),
                    ],
                    if (_sending) ...[
                      const SizedBox(height: 16),
                      const LinearProgressIndicator(),
                    ],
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
