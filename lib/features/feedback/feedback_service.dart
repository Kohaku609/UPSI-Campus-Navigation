import '../../core/campus.dart';
import '../auth/account_service.dart';

enum FeedbackKind {
  feedback('Feedback'),
  report('Report');

  const FeedbackKind(this.label);
  final String label;
}

enum FeedbackStatus {
  newItem('new', 'New'),
  inReview('in_review', 'In review'),
  resolved('resolved', 'Resolved');

  const FeedbackStatus(this.value, this.label);
  final String value, label;
}

class FeedbackEntry {
  const FeedbackEntry({
    required this.id,
    required this.kind,
    required this.subject,
    required this.message,
    required this.campus,
    required this.locationName,
    required this.email,
    required this.status,
    required this.createdAt,
  });

  factory FeedbackEntry.fromJson(Map<String, dynamic> row) => FeedbackEntry(
    id: row['id'] as String,
    kind: FeedbackKind.values.byName(row['kind'] as String),
    subject: row['subject'] as String,
    message: row['message'] as String,
    campus: Campus.values.byName(row['campus'] as String),
    locationName: row['location_name'] as String?,
    email: row['submitted_email'] as String?,
    status: FeedbackStatus.values.singleWhere((s) => s.value == row['status']),
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
  );

  final String id, subject, message;
  final FeedbackKind kind;
  final Campus campus;
  final String? locationName, email;
  final FeedbackStatus status;
  final DateTime createdAt;
}

class FeedbackService {
  const FeedbackService(this.account);

  final AccountService account;
  static const pageSize = 50;
  bool get configured => account.configured;

  Future<void> submit({
    required FeedbackKind kind,
    required Campus campus,
    required String subject,
    required String message,
    String? locationName,
  }) async {
    if (await account.isAdmin()) {
      throw StateError('Admin accounts cannot submit feedback');
    }
    await account.client!.from('feedback_submissions').insert({
      'kind': kind.name,
      'campus': campus.name,
      'subject': subject.trim(),
      'message': message.trim(),
      'location_name': locationName?.trim().isEmpty == true
          ? null
          : locationName?.trim(),
    });
  }

  Future<List<FeedbackEntry>> inbox({
    FeedbackKind? kind,
    FeedbackStatus? status,
    int offset = 0,
  }) async {
    if (!await account.isAdmin()) throw StateError('Admin access required');
    var query = account.client!.from('feedback_submissions').select();
    if (kind != null) query = query.eq('kind', kind.name);
    if (status != null) query = query.eq('status', status.value);
    final records = await query
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .range(offset, offset + pageSize - 1);
    return records.map(FeedbackEntry.fromJson).toList();
  }

  Future<List<FeedbackEntry>> mine({int offset = 0}) async {
    final userId = account.user?.id;
    if (userId == null || account.client == null) {
      throw StateError('Sign in to view your feedback');
    }
    final records = await account.client!
        .from('feedback_submissions')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .range(offset, offset + pageSize - 1);
    return records.map(FeedbackEntry.fromJson).toList();
  }

  Future<void> setStatus(String id, FeedbackStatus status) async {
    if (!await account.isAdmin()) throw StateError('Admin access required');
    await account.client!
        .from('feedback_submissions')
        .update({'status': status.value})
        .eq('id', id)
        .select('id')
        .single();
  }
}
