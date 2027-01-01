import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/features/auth/account_service.dart';
import 'package:upsi_campus_navigation/features/feedback/feedback_service.dart';
import 'package:upsi_campus_navigation/features/feedback/my_feedback_page.dart';
import 'package:upsi_campus_navigation/features/profile/profile_page.dart';
import 'package:upsi_campus_navigation/features/profile/profile_service.dart';

const _user = User(
  id: 'profile-test-id',
  appMetadata: {},
  userMetadata: {'full_name': 'Campus Student'},
  aud: 'authenticated',
  createdAt: '2027-01-01T00:00:00Z',
  email: 'student@example.com',
);

class _Account extends AccountService {
  @override
  User get user => _user;
}

class _Profiles extends ProfileService {
  _Profiles() : super(_Account(), _user.id);

  String name = 'Campus Student';
  bool fail = false;

  @override
  bool get configured => true;

  @override
  Future<ProfileInfo> load() async =>
      ProfileInfo(displayName: name, email: _user.email!);

  @override
  Future<void> save(
    String name, {
    Uint8List? newAvatar,
    DateTime? birthDate,
    CampusAffiliation? affiliation,
  }) async {
    if (fail) throw StateError('Offline');
    this.name = name.trim();
  }
}

class _Feedback extends FeedbackService {
  _Feedback() : super(_Account());

  @override
  Future<List<FeedbackEntry>> mine({int offset = 0}) async => [
    FeedbackEntry(
      id: 'my-report',
      kind: FeedbackKind.report,
      subject: 'Campus pin correction',
      message: 'Please check the building entrance.',
      campus: Campus.ksas,
      locationName: 'KAB',
      email: _user.email,
      status: FeedbackStatus.inReview,
      createdAt: DateTime(2027, 1, 2),
    ),
  ];
}

void main() {
  test('Age changes on the birthday', () {
    final birth = DateTime(2000, 6, 15);
    expect(ProfileInfo.ageFor(birth, DateTime(2027, 6, 14)), 26);
    expect(ProfileInfo.ageFor(birth, DateTime(2027, 6, 15)), 27);
    expect(ProfileInfo.ageFor(null, DateTime(2027)), isNull);
  });
  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> start(
    WidgetTester tester,
    _Profiles profiles, {
    bool admin = false,
    VoidCallback? onAdmin,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ProfilePage(
            user: _user,
            service: profiles,
            admin: Future.value(admin),
            onRetryRole: () {},
            onAdmin: onAdmin ?? () {},
            onContinue: () {},
            onLogout: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('User edits their profile and can retry a failed save', (
    tester,
  ) async {
    final profiles = _Profiles();
    await start(tester, profiles);
    expect(find.text('Campus Student'), findsOneWidget);
    expect(find.text('My feedback & reports'), findsOneWidget);
    expect(find.text('Admin dashboard'), findsNothing);
    await press(tester, find.text('Edit profile'));
    expect(find.text('Change photo'), findsOneWidget);
    expect(find.text('Your account email cannot be edited.'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Account email'), findsNothing);
    final nameField = find.widgetWithText(TextFormField, 'Display name');
    await tester.enterText(nameField, '');
    await press(tester, find.text('Save changes'));
    expect(find.text('Enter your name'), findsOneWidget);
    await tester.enterText(nameField, 'New Student Name');
    profiles.fail = true;
    await press(tester, find.text('Save changes'));
    expect(find.textContaining('Could not save your profile'), findsOneWidget);
    expect(find.text('New Student Name'), findsOneWidget);
    profiles.fail = false;
    await press(tester, find.text('Save changes'));
    expect(profiles.name, 'New Student Name');
    expect(find.text('New Student Name'), findsOneWidget);
    expect(find.text('Profile updated'), findsOneWidget);
  });

  testWidgets('Admin profile provides dashboard and hides personal feedback', (
    tester,
  ) async {
    var opened = false;
    await start(tester, _Profiles(), admin: true, onAdmin: () => opened = true);
    expect(find.text('Administrator'), findsOneWidget);
    expect(find.text('My feedback & reports'), findsNothing);
    await press(tester, find.text('Admin dashboard'));
    expect(opened, isTrue);
  });

  testWidgets('User history displays report status without admin controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MyFeedbackPage(service: _Feedback()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Campus pin correction'), findsOneWidget);
    expect(find.text('In review'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<FeedbackStatus>), findsNothing);
  });
}
