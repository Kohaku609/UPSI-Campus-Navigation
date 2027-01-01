import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsi_campus_navigation/app.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/core/campus_landscape.dart';
import 'package:upsi_campus_navigation/core/campus_place.dart';
import 'package:upsi_campus_navigation/data/campus_locations.dart';
import 'package:upsi_campus_navigation/features/home/widgets/home_header.dart';
import 'package:upsi_campus_navigation/features/locations/place_tile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final fonts = FontLoader('Poppins');
    for (final weight in ['Regular', 'Medium', 'SemiBold']) {
      fonts.addFont(rootBundle.load('assets/fonts/Poppins-$weight.ttf'));
    }
    await fonts.load();
  });

  Future<void> start(WidgetTester tester, Size size, {double scale = 1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const CampusApp());
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, Finder button) async {
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Account setup screens and guest access work before Supabase configuration',
    (tester) async {
      await start(tester, const Size(390, 844));
      await press(tester, find.text('Log in / Register'));
      expect(
        find.textContaining('Account service is not connected yet'),
        findsOneWidget,
      );
      final login = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Log in'),
      );
      expect(login.onPressed, isNull);
      await press(tester, find.text('New here? Register'));
      expect(find.text('Confirm password'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Register'))
            .onPressed,
        isNull,
      );
      await press(tester, find.text('Continue as guest'));
      expect(find.byType(HomeHeader), findsOneWidget);
      await press(tester, find.byTooltip('Account'));
      expect(find.text('Welcome back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final campus in Campus.values) {
    testWidgets('Welcome, artwork and office shortcut use ${campus.code}', (
      tester,
    ) async {
      await start(tester, const Size(390, 844));
      await press(tester, find.byKey(ValueKey(campus)));
      expect(
        tester.widget<CampusLandscape>(find.byType(CampusLandscape)).campus,
        campus,
      );
      await press(tester, find.text('Log in / Register'));
      await press(tester, find.text('Continue as guest'));
      expect(tester.widget<HomeHeader>(find.byType(HomeHeader)).campus, campus);
      expect(
        tester.widget<CampusLandscape>(find.byType(CampusLandscape)).campus,
        campus,
      );
      expect(find.text(campus.title), findsOneWidget);
      final offices = locationsFor(
        campus,
      ).where((p) => p.category == Category.office);
      final shortcut = find
          .ancestor(of: find.text('Office'), matching: find.byType(InkWell))
          .first;
      expect(
        find.descendant(
          of: shortcut,
          matching: find.text('${offices.length} places'),
        ),
        findsOneWidget,
      );
      await press(tester, find.text('Office'));
      await tester.enterText(find.byType(TextField), 'Polis Bantuan');
      await tester.pumpAndSettle();
      expect(
        tester.widget<PlaceTile>(find.byType(PlaceTile)).place.id,
        'PB-${campus.code}',
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(320, 568), const Size(740, 360)]) {
    testWidgets('Welcome and home scroll with large text at $size', (
      tester,
    ) async {
      await start(tester, size, scale: 1.5);
      await press(tester, find.byKey(const ValueKey(Campus.ksas)));
      await press(tester, find.text('Log in / Register'));
      await press(tester, find.text('Continue as guest'));
      expect(find.text(Campus.ksas.title), findsOneWidget);
      await press(tester, find.text('College'));
      expect(find.widgetWithText(ChoiceChip, 'College'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
