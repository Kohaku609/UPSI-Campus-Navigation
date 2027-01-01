import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../../core/meta_footer.dart';
import 'feedback_service.dart';

class MyFeedbackPage extends StatefulWidget {
  const MyFeedbackPage({super.key, required this.service});

  final FeedbackService service;

  @override
  State<MyFeedbackPage> createState() => _MyFeedbackPageState();
}

class _MyFeedbackPageState extends State<MyFeedbackPage> {
  final _entries = <FeedbackEntry>[];
  late final _userId = widget.service.account.user?.id;
  StreamSubscription<AuthState>? _auth;
  bool _loading = false;
  bool _hasMore = false;
  String? _error;

  bool get _sessionMatches =>
      _userId != null && widget.service.account.user?.id == _userId;

  @override
  void initState() {
    super.initState();
    _auth = widget.service.account.changes?.listen((_) {
      if (!mounted || _sessionMatches) return;
      setState(() {
        _entries.clear();
        _hasMore = false;
        _loading = false;
        _error = 'Your session has ended. Log in again.';
      });
    }, onError: (Object _) {});
    _load(reset: true);
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    if (_loading || !_sessionMatches) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.service.mine(
        offset: reset ? 0 : _entries.length,
      );
      if (!mounted || !_sessionMatches) return;
      setState(() {
        if (reset) _entries.clear();
        _entries.addAll(items);
        _hasMore = items.length == FeedbackService.pageSize;
      });
    } catch (_) {
      if (mounted && _sessionMatches) {
        setState(
          () => _error = 'Unable to load your submissions. Please try again.',
        );
      }
    } finally {
      if (mounted && _sessionMatches) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My feedback & reports')),
    backgroundColor: AppTheme.mist,
    bottomNavigationBar: const SafeArea(
      top: false,
      child: MetaFooter(compact: true),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: RefreshIndicator(
            onRefresh: () => _load(reset: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                const Text('Your submissions', style: AppTheme.heading),
                const SizedBox(height: 5),
                const Text(
                  'Track feedback and reports you have sent to the campus administrator.',
                  style: AppTheme.supporting,
                ),
                const SizedBox(height: 18),
                if (_loading) const LinearProgressIndicator(),
                if (_error != null) ...[
                  Text(_error!, style: TextStyle(color: Colors.red.shade700)),
                  if (_sessionMatches)
                    TextButton(
                      onPressed: _loading ? null : () => _load(reset: true),
                      child: const Text('Try again'),
                    ),
                ],
                if (!_loading && _error == null && _entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Icon(
                          Icons.rate_review_outlined,
                          color: AppTheme.blue,
                          size: 42,
                        ),
                        SizedBox(height: 14),
                        Text('No submissions yet', style: AppTheme.heading),
                        SizedBox(height: 6),
                        Text(
                          'Your feedback and reports will appear here.',
                          textAlign: TextAlign.center,
                          style: AppTheme.supporting,
                        ),
                      ],
                    ),
                  ),
                for (final entry in _entries) ...[
                  _SubmissionCard(entry: entry),
                  const SizedBox(height: 12),
                ],
                if (_hasMore)
                  OutlinedButton(
                    onPressed: _loading ? null : () => _load(reset: false),
                    child: const Text('Load more'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({required this.entry});

  final FeedbackEntry entry;

  @override
  Widget build(BuildContext context) {
    final color = switch (entry.status) {
      FeedbackStatus.newItem => AppTheme.blue,
      FeedbackStatus.inReview => const Color(0xFF9C5900),
      FeedbackStatus.resolved => AppTheme.green,
    };
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                entry.kind.label,
                style: AppTheme.heading.copyWith(fontSize: 13),
              ),
              Text(entry.campus.code, style: AppTheme.supporting),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  entry.status.label,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(entry.subject, style: AppTheme.heading),
          const SizedBox(height: 5),
          SelectableText(entry.message, style: AppTheme.supporting),
          if (entry.locationName != null)
            Text('Location: ${entry.locationName}', style: AppTheme.supporting),
          const SizedBox(height: 10),
          Text(
            MaterialLocalizations.of(context).formatShortDate(entry.createdAt),
            style: AppTheme.supporting.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
