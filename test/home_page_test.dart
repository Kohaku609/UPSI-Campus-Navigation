import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/core/campus_place.dart';
import 'package:upsi_campus_navigation/data/ksajs_locations.dart';
import 'package:upsi_campus_navigation/data/ksas_locations.dart';

import 'package:upsi_campus_navigation/features/home/home_page.dart';
import 'package:upsi_campus_navigation/features/home/widgets/home_header.dart';
import 'package:upsi_campus_navigation/features/map/campus_map.dart';
import 'package:upsi_campus_navigation/features/nearby/location_service.dart';

class _FakeMap extends CampusMap {
  final calls = <CampusPlace?>[];

  @override
  Future<void> open(BuildContext context, [CampusPlace? place]) async {
    calls.add(place);
  }
}

class _FakeLocation extends LocationService {
  int calls = 0;
  LocationProblem? problem;
  LocationProblem? openedSettings;

  @override
  Future<LocationFix> current() async {
    calls++;
    if (problem != null) throw problem!;
    return const LocationFix((latitude: 3.6879451, longitude: 101.5259188));
  }

  @override
  Future<bool> settings(LocationProblem problem) async {
    openedSettings = problem;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final fonts = FontLoader('Poppins');
    for (final weight in ['Regular', 'Medium', 'SemiBold']) {
      fonts.addFont(rootBundle.load('assets/fonts/Poppins-$weight.ttf'));
    }
    await fonts.load();
  });

  late _FakeMap map;
  late _FakeLocation location;

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    map = _FakeMap();
    location = _FakeLocation();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: HomePage(map: map, location: location),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> closeSheet(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();
  }

  test('Greeting changes by hour', () {
    expect(greetingFor(8), 'Good morning,');
    expect(greetingFor(12), 'Good afternoon,');
    expect(greetingFor(18), 'Good evening,');
  });

  test('Directory covers the categories and supports Malay and English', () {
    expect(
      ksajsLocations.map((p) => p.id).toSet(),
      hasLength(ksajsLocations.length),
    );
    expect(
      [...ksajsLocations, ...ksasLocations].map((p) => p.category).toSet(),
      containsAll(Category.values),
    );
    for (final query in ['  fakulti KOMPUTERAN', 'fkmt', 'meta-technology']) {
      expect(ksajsLocations.where((p) => p.matches(query)).single.id, 'FKMT');
    }
    expect(
      ksajsLocations.firstWhere((p) => p.matches('dewan kuliah')).id,
      'KDK',
    );
    for (final query in ['parking', 'parkir', 'tempat letak kereta']) {
      expect(
        [...ksajsLocations, ...ksasLocations].where((p) => p.matches(query)),
        isEmpty,
      );
    }
    expect(distanceLabel(2051), '2.1 km');
  });

  testWidgets('Three Home buttons open the campus overview without GPS', (
    tester,
  ) async {
    await start(tester);
    expect(location.calls, 0);
    await tap(tester, find.byTooltip('Open UPSI campus map'));
    await tap(tester, find.text('Campus Map'));
    await tap(tester, find.text('Map'));
    expect(map.calls, [null, null, null]);
    expect(location.calls, 0);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets(
    'All search entry points support typing, reset, details and map',
    (tester) async {
      await start(tester);
      for (final label in [
        'Search building or facility',
        'Search Destination',
        'Search',
      ]) {
        await tap(tester, find.text(label));
        final field = find.byType(TextField);
        expect(tester.testTextInput.isVisible, isTrue);
        await tester.enterText(field, 'zzzz');
        await tester.pumpAndSettle();
        expect(find.text('No matching locations'), findsOneWidget);
        await tap(tester, find.text('Show all locations'));
        await tester.enterText(field, 'ptb');
        await tester.pumpAndSettle();
        await tap(tester, find.byTooltip('Clear search'));
        await tester.enterText(field, 'Tuanku Bainun');
        await tester.pumpAndSettle();
        await tap(tester, find.text('Tuanku Bainun Library'));
        await tap(tester, find.text('View on map'));
        expect(map.calls.last?.id, 'PTB');
        await closeSheet(tester);
        await closeSheet(tester);
      }
      expect(location.calls, 0);
    },
  );

  testWidgets(
    'Popular categories, blocks and See all apply the right filters',
    (tester) async {
      await start(tester);
      expect(find.text('Parking Area'), findsNothing);
      for (final category in [
        Category.faculty,
        Category.library,
        Category.cafeteria,
        Category.surau,
        Category.block,
      ]) {
        await tap(tester, find.text(category.label));
        final chip = find.byWidgetPredicate(
          (w) => w is ChoiceChip && w.selected,
        );
        expect(
          find.descendant(of: chip, matching: find.text(category.label)),
          findsOneWidget,
        );
        final first = ksajsLocations.firstWhere((p) => p.category == category);
        expect(find.text(first.name), findsOneWidget);
        await tap(tester, find.text('All'));
        expect(
          find.textContaining('${ksajsLocations.length} locations'),
          findsOneWidget,
        );
        await closeSheet(tester);
      }
      await tap(tester, find.text('See all'));
      expect(
        find.textContaining('${ksajsLocations.length} locations'),
        findsOneWidget,
      );
      await tap(tester, find.widgetWithText(ChoiceChip, 'Faculty'));
      expect(find.text('Tuanku Bainun Library'), findsNothing);
      await closeSheet(tester);
    },
  );

  testWidgets('Help opens from both buttons and Android Back dismisses it', (
    tester,
  ) async {
    await start(tester);
    for (final index in [0, 1]) {
      await tap(tester, find.text('Help').at(index));
      expect(find.text('Find a destination'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Find a destination'), findsNothing);
    }
  });

  testWidgets('Nearby requests once, sorts from the GPS fix, and refreshes', (
    tester,
  ) async {
    await start(tester);
    expect(location.calls, 0);
    await tap(tester, find.text('Nearby Facilities'));
    expect(location.calls, 1);
    expect(find.textContaining('·  0 m'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Surau An-Nur')).dy,
      lessThan(tester.getTopLeft(find.text('Tuanku Bainun Library')).dy),
    );
    await tap(tester, find.text('Refresh location'));
    expect(location.calls, 2);
    await closeSheet(tester);
  });

  testWidgets('Denied/off/blocked GPS provides settings, browse and retry', (
    tester,
  ) async {
    await start(tester);
    location.problem = LocationProblem.denied;
    await tap(tester, find.text('Nearby Facilities'));
    expect(find.text(LocationProblem.denied.message), findsOneWidget);
    await tap(tester, find.text('Browse without location'));
    expect(find.byType(TextField), findsOneWidget);
    await closeSheet(tester);
    for (final problem in [LocationProblem.disabled, LocationProblem.blocked]) {
      location.problem = problem;
      await tap(tester, find.text('Try again'));
      expect(find.text(problem.message), findsOneWidget);
      await tap(tester, find.text('Open settings'));
      expect(location.openedSettings, problem);
    }
    location.problem = null;
    await tap(tester, find.text('Try again'));
    expect(find.text('Surau An-Nur'), findsOneWidget);
  });

  testWidgets('Small screen, large text, keyboard, and Home scroll-to-top', (
    tester,
  ) async {
    await start(tester, size: const Size(320, 640), scale: 1.5);
    await tester.fling(find.byType(ListView), const Offset(0, -900), 1500);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Home'));
    expect(tester.getTopLeft(find.byType(HomeHeader)).dy, closeTo(20, 1));
    await tap(tester, find.text('Search building or facility'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
