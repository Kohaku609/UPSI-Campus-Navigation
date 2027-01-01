import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/campus.dart';
import '../../core/meta_footer.dart';
import 'feedback_service.dart';

class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key, required this.service, required this.campus});

  final FeedbackService service;
  final Campus campus;

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  final _location = TextEditingController();
  late Campus _campus = widget.campus;
  FeedbackKind _kind = FeedbackKind.feedback;
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending ||
        !widget.service.configured ||
        !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.service.submit(
        kind: _kind,
        campus: _campus,
        subject: _subject.text,
        message: _message.text,
        locationName: _kind == FeedbackKind.report ? _location.text : null,
      );
      if (!mounted) return;
      _subject.clear();
      _message.clear();
      _location.clear();
      setState(() => _sent = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not send your message. Check your internet connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Feedback & reports')),
    backgroundColor: AppTheme.mist,
    bottomNavigationBar: const SafeArea(
      top: false,
      child: MetaFooter(compact: true),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_sent) ...[
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.green,
                  size: 72,
                ),
                const SizedBox(height: 16),
                Text(
                  'Message received',
                  textAlign: TextAlign.center,
                  style: AppTheme.heading.copyWith(fontSize: 24),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your submission has been sent to the campus navigation admin.',
                  textAlign: TextAlign.center,
                  style: AppTheme.supporting,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => setState(() => _sent = false),
                  child: const Text('Send another'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to campus'),
                ),
              ] else ...[
                Text(
                  'Help improve campus navigation',
                  style: AppTheme.heading.copyWith(fontSize: 23),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Send a suggestion or report an issue with a building, GPS or directions.',
                  style: AppTheme.supporting,
                ),
                const SizedBox(height: 20),
                SegmentedButton<FeedbackKind>(
                  segments: const [
                    ButtonSegment(
                      value: FeedbackKind.feedback,
                      label: Text('Feedback'),
                      icon: Icon(Icons.chat_bubble_outline),
                    ),
                    ButtonSegment(
                      value: FeedbackKind.report,
                      label: Text('Report'),
                      icon: Icon(Icons.flag_outlined),
                    ),
                  ],
                  selected: {_kind},
                  onSelectionChanged: _sending
                      ? null
                      : (value) => setState(() => _kind = value.single),
                ),
                const SizedBox(height: 18),
                Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<Campus>(
                        initialValue: _campus,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Campus'),
                        items: [
                          for (final campus in Campus.values)
                            DropdownMenuItem(
                              value: campus,
                              child: Text('${campus.code} · ${campus.label}'),
                            ),
                        ],
                        onChanged: _sending
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _campus = value);
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _subject,
                        enabled: !_sending,
                        maxLength: 120,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: _kind == FeedbackKind.report
                              ? 'Issue title'
                              : 'Subject',
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 3
                            ? 'Enter at least 3 characters'
                            : null,
                      ),
                      if (_kind == FeedbackKind.report) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _location,
                          enabled: !_sending,
                          maxLength: 120,
                          decoration: const InputDecoration(
                            labelText: 'Building or location (optional)',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _message,
                        enabled: !_sending,
                        minLines: 5,
                        maxLines: 8,
                        maxLength: 2000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: _kind == FeedbackKind.report
                              ? 'Describe the issue'
                              : 'Your feedback',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 10
                            ? 'Enter at least 10 characters'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.service.account.user == null
                            ? 'You are submitting as a guest.'
                            : 'Your account email will be visible to the admin reviewing this message.',
                        style: AppTheme.supporting,
                      ),
                      if (!widget.service.configured)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Feedback service is not connected.',
                            style: AppTheme.supporting,
                          ),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            _error!,
                            style: AppTheme.supporting.copyWith(
                              color: Colors.red.shade700,
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _sending || !widget.service.configured
                            ? null
                            : _submit,
                        icon: _sending
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send_rounded),
                        label: Text(
                          _sending
                              ? 'Sending…'
                              : 'Send ${_kind.label.toLowerCase()}',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
