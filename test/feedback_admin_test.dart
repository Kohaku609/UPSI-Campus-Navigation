import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/features/auth/account_service.dart';
import 'package:upsi_campus_navigation/features/feedback/feedback_page.dart';
import 'package:upsi_campus_navigation/features/feedback/feedback_service.dart';
import 'package:upsi_campus_navigation/features/admin/admin_inbox_page.dart';
import 'package:upsi_campus_navigation/features/home/home_page.dart';

class _AdminAccount extends AccountService {
  @override
  User get user => const User(
    id: 'admin-test-id',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    email: 'admin@example.com',
    createdAt: '2027-01-01T00:00:00Z',
  );

  @override
  Future<bool> isAdmin() async => true;
}

class _Feedback extends FeedbackService {
  _Feedback(super.account);

  FeedbackKind? sentKind;
  String? sentLocation;
  String? sentSubject;
  FeedbackStatus currentStatus = FeedbackStatus.newItem;
  bool fail = false;

  @override
  bool get configured => true;

  @override
  Future<void> submit({
    required FeedbackKind kind,
    required Campus campus,
    required String subject,
    required String message,
    String? locationName,
  }) async {
    if (fail) throw StateError('offline');
    sentKind = kind;
    sentSubject = subject;
    sentLocation = locationName;
  }

  @override
  Future<List<FeedbackEntry>> inbox({
    FeedbackKind? kind,
    FeedbackStatus? status,
    int offset = 0,
  }) async {
    if (kind == FeedbackKind.feedback ||
        (status != null && status != currentStatus)) {
      return [];
    }
    return [
      FeedbackEntry(
        id: 'test-report',
        kind: FeedbackKind.report,
        subject: 'Pin correction',
        message: 'Please check the entrance location.',
        campus: Campus.ksas,
        locationName: 'KAB',
        email: null,
        status: currentStatus,
        createdAt: DateTime(2027, 1, 2),
      ),
    ];
  }

  @override
  Future<void> setStatus(String id, FeedbackStatus status) async {
    expect(id, 'test-report');
    currentStatus = status;
  }
}

void main() {
  testWidgets('Admin campus homepage hides feedback submission', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomePage(account: _AdminAccount()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Feedback & reports'), findsNothing);
    await expectLater(
      FeedbackService(_AdminAccount()).submit(
        kind: FeedbackKind.feedback,
        campus: Campus.ksas,
        subject: 'Suggestion',
        message: 'Admin submission',
      ),
      throwsStateError,
    );
  });

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Guest report retries without losing entered details', (
    tester,
  ) async {
    final service = _Feedback(const AccountService())..fail = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: FeedbackPage(service: service, campus: Campus.ksas),
      ),
    );
    await press(tester, find.text('Report'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Issue title'),
      'Wrong entrance',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Building or location (optional)'),
      'KAB',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Describe the issue'),
      'Please check the pin for the building.',
    );
    await press(tester, find.text('Send report'));
    expect(find.textContaining('Could not send your message'), findsOneWidget);
    expect(find.text('Wrong entrance'), findsOneWidget);
    service.fail = false;
    await press(tester, find.text('Send report'));
    expect(service.sentKind, FeedbackKind.report);
    expect(service.sentLocation, 'KAB');
    expect(service.sentSubject, 'Wrong entrance');
    expect(find.text('Message received'), findsOneWidget);
    await press(tester, find.text('Send another'));
    await press(tester, find.text('Feedback'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Subject'),
      'Suggestion',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Your feedback'),
      'It would be useful to have more facilities.',
    );
    await press(tester, find.text('Send feedback'));
    expect(service.sentKind, FeedbackKind.feedback);
    expect(service.sentLocation, isNull);
    expect(find.text('Message received'), findsOneWidget);
  });

  testWidgets('Admin can filter reports and review submission status', (
    tester,
  ) async {
    final service = _Feedback(_AdminAccount());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AdminInboxPage(service: service),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pin correction'), findsOneWidget);
    for (final label in ['All', 'Feedback', 'Report']) {
      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, label),
      );
      expect(chip.labelStyle?.color, Colors.black);
      expect(chip.backgroundColor, Colors.white);
      expect(chip.selectedColor, AppTheme.ice);
    }
    await press(tester, find.widgetWithText(ChoiceChip, 'Feedback'));
    expect(find.text('No submissions yet'), findsOneWidget);
    await press(tester, find.widgetWithText(ChoiceChip, 'Report'));
    expect(find.text('Pin correction'), findsOneWidget);
    await press(tester, find.byType(DropdownButtonFormField<FeedbackStatus>));
    await press(tester, find.text('Resolved').last);
    expect(service.currentStatus, FeedbackStatus.resolved);
    expect(find.text('Status updated'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
