import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../../core/meta_footer.dart';
import '../feedback/feedback_service.dart';

class AdminInboxPage extends StatefulWidget {
  const AdminInboxPage({super.key, required this.service});

  final FeedbackService service;

  @override
  State<AdminInboxPage> createState() => _AdminInboxPageState();
}

class _AdminInboxPageState extends State<AdminInboxPage> {
  final _entries = <FeedbackEntry>[];
  FeedbackKind? _kind;
  FeedbackStatus? _status;
  bool _loading = false;
  bool _hasMore = false;
  bool _updating = false;
  int _offset = 0;
  int _request = 0;
  String? _error;
  String? _userId;
  StreamSubscription<AuthState>? _auth;

  @override
  void initState() {
    super.initState();
    _userId = widget.service.account.user?.id;
    _auth = widget.service.account.changes?.listen((_) {
      if (!mounted || widget.service.account.user?.id == _userId) return;
      _request++;
      setState(() {
        _entries.clear();
        _hasMore = false;
        _loading = false;
        _updating = false;
        _error = 'Admin session ended. Log in again.';
      });
    }, onError: (Object _) {});
    _load(reset: true);
  }

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }

  bool get _sessionMatches =>
      _userId != null && widget.service.account.user?.id == _userId;

  Future<void> _load({required bool reset}) async {
    if (_loading || !_sessionMatches) return;
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _entries.clear();
        _offset = 0;
        _hasMore = false;
      }
    });
    try {
      final results = await widget.service.inbox(
        kind: _kind,
        status: _status,
        offset: _offset,
      );
      if (!mounted || request != _request || !_sessionMatches) return;
      setState(() {
        final ids = _entries.map((entry) => entry.id).toSet();
        _entries.addAll(results.where((entry) => ids.add(entry.id)));
        _offset += results.length;
        _hasMore = results.length == FeedbackService.pageSize;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(
          () => _error =
              'Unable to load the inbox. Check your connection and admin access.',
        );
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _update(FeedbackEntry entry, FeedbackStatus status) async {
    if (_updating || _loading || !_sessionMatches || entry.status == status) {
      return;
    }
    setState(() => _updating = true);
    try {
      await widget.service.setStatus(entry.id, status);
      if (!mounted || !_sessionMatches) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Status updated')));
      await _load(reset: true);
    } catch (_) {
      if (mounted && _sessionMatches) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot update status. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Admin dashboard'),
      actions: [
        IconButton(
          tooltip: 'Refresh inbox',
          onPressed: _loading || _updating || !_sessionMatches
              ? null
              : () => _load(reset: true),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
    backgroundColor: AppTheme.mist,
    bottomNavigationBar: const SafeArea(
      top: false,
      child: MetaFooter(compact: true),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: RefreshIndicator(
            onRefresh: () => _load(reset: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                Text(
                  'Feedback inbox',
                  style: AppTheme.heading.copyWith(fontSize: 24),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Review suggestions and reports submitted from the campus app.',
                  style: AppTheme.supporting,
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final kind in <FeedbackKind?>[
                      null,
                      ...FeedbackKind.values,
                    ])
                      ChoiceChip(
                        label: Text(kind?.label ?? 'All'),
                        labelStyle: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                        ),
                        backgroundColor: Colors.white,
                        selectedColor: AppTheme.ice,
                        checkmarkColor: Colors.black,
                        selected: _kind == kind,
                        onSelected: _loading || _updating || !_sessionMatches
                            ? null
                            : (_) {
                                setState(() => _kind = kind);
                                _load(reset: true);
                              },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<FeedbackStatus?>(
                  initialValue: _status,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All statuses'),
                    ),
                    for (final status in FeedbackStatus.values)
                      DropdownMenuItem(
                        value: status,
                        child: Text(status.label),
                      ),
                  ],
                  onChanged: _loading || _updating || !_sessionMatches
                      ? null
                      : (value) {
                          setState(() => _status = value);
                          _load(reset: true);
                        },
                ),
                const SizedBox(height: 16),
                if (_loading) const LinearProgressIndicator(),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      _error!,
                      style: AppTheme.supporting.copyWith(
                        color: Colors.red.shade700,
                      ),
                    ),
                  ),
                if (!_sessionMatches)
                  const Text(
                    'Sign in with your admin account to view submissions.',
                    style: AppTheme.supporting,
                  )
                else if (!_loading && _entries.isEmpty && _error == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No submissions yet',
                        style: AppTheme.supporting,
                      ),
                    ),
                  ),
                for (final entry in _entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _FeedbackCard(
                      entry: entry,
                      enabled: !_loading && !_updating && _sessionMatches,
                      onStatus: (value) => _update(entry, value),
                    ),
                  ),
                if (_hasMore)
                  OutlinedButton(
                    onPressed: _loading || _updating
                        ? null
                        : () => _load(reset: false),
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

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    required this.entry,
    required this.enabled,
    required this.onStatus,
  });

  final FeedbackEntry entry;
  final bool enabled;
  final ValueChanged<FeedbackStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatShortDate(entry.createdAt);
    final time = TimeOfDay.fromDateTime(entry.createdAt).format(context);
    final report = entry.kind == FeedbackKind.report;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(
                  report ? Icons.flag_outlined : Icons.chat_bubble_outline,
                  color: report ? Colors.deepOrange : AppTheme.blue,
                  size: 19,
                ),
                Text(
                  entry.kind.label,
                  style: TextStyle(
                    color: report ? Colors.deepOrange : AppTheme.blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(entry.campus.code, style: AppTheme.supporting),
                Text(
                  '$date · $time',
                  style: AppTheme.supporting.copyWith(fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(entry.subject, style: AppTheme.heading),
            const SizedBox(height: 6),
            SelectableText(entry.message, style: AppTheme.supporting),
            if (entry.locationName != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Location · ${entry.locationName}',
                  style: AppTheme.supporting,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              entry.email ?? 'Guest',
              style: AppTheme.supporting.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<FeedbackStatus>(
              initialValue: entry.status,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Review status'),
              items: [
                for (final status in FeedbackStatus.values)
                  DropdownMenuItem(value: status, child: Text(status.label)),
              ],
              onChanged: enabled
                  ? (value) {
                      if (value != null) onStatus(value);
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
