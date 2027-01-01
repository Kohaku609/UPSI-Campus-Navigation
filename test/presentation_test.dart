import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsi_campus_navigation/app.dart';
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/data/ksajs_locations.dart';
import 'package:upsi_campus_navigation/data/ksas_locations.dart';
import 'package:upsi_campus_navigation/features/directions/drive_network.dart';
import 'package:upsi_campus_navigation/core/campus.dart';

import 'package:upsi_campus_navigation/features/directions/walk_network.dart';
import 'package:upsi_campus_navigation/features/directions/route_session.dart';
import 'package:upsi_campus_navigation/features/home/home_page.dart';
import 'package:upsi_campus_navigation/features/locations/location_details_page.dart';
import 'package:upsi_campus_navigation/features/map/local_campus_layer.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';
import 'package:upsi_campus_navigation/features/map/open_campus_layer.dart';
import 'package:upsi_campus_navigation/features/nearby/location_service.dart';

class _Location extends LocationService {
  int requests = 0;
  @override
  Future<LocationFix> current() async {
    requests++;
    final p = ksajsLocations.firstWhere((place) => place.id == 'PTB');
    return LocationFix((latitude: p.latitude, longitude: p.longitude));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final faculty = ksajsLocations.firstWhere((p) => p.id == 'FKMT');
  final library = ksajsLocations.firstWhere((p) => p.id == 'PTB');

  setUpAll(() async {
    await CampusShapes.load(Campus.ksajs);
    await CampusShapes.load(Campus.ksajs, intercampus: true);
    await DriveNetwork.load();
    await WalkNetwork.forCampus(Campus.ksajs);
    await WalkNetwork.forCampus(Campus.ksas);
  });

  void phone(WidgetTester tester, {Size size = const Size(390, 844)}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
  }

  Future<void> press(WidgetTester tester, String text) async {
    final control = find.text(text);
    await tester.ensureVisible(control);
    await tester.pumpAndSettle();
    await tester.tap(control);
    await tester.pumpAndSettle();
  }

  testWidgets('Welcome replaces itself with Home on small screens', (
    tester,
  ) async {
    phone(tester, size: const Size(320, 568));
    await tester.pumpWidget(const CampusApp());
    expect(find.text('Explore campus'), findsNothing);
    expect(find.text('Continue as guest'), findsNothing);
    await press(tester, 'Log in / Register');
    await press(tester, 'Continue as guest');
    expect(find.byType(HomePage), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.byType(HomePage))).canPop(),
      isFalse,
    );
  });

  testWidgets(
    'Cross-campus location fix is reused for the offline preview and directions',
    (tester) async {
      phone(tester, size: const Size(320, 600));
      final service = _Location();
      RouteSession? selected;
      final start = ksasLocations.singleWhere((p) => p.id == 'B8');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: LocationDetailsPage(
            place: faculty,
            origin: start.point,
            location: service,
            onDirections: (s) => selected = s,
            onView: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Driving distance'), findsOneWidget);
      expect(find.text('Estimated drive'), findsOneWidget);
      expect(find.byType(TileLayer), findsNothing);
      expect(
        tester
            .widget<LocalCampusLayer>(find.byType(LocalCampusLayer))
            .intercampus,
        isTrue,
      );
      await press(tester, 'Directions');
      expect(selected!.route.driving, isTrue);
      expect(selected!.route.origin, start.point);
      expect(selected!.route.destination, faculty.point);
      expect(selected!.live, isTrue);
      expect(service.requests, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('An expired Nearby origin cannot start a live trip', (
    tester,
  ) async {
    phone(tester);
    final service = _Location();
    bool askedForStart = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LocationDetailsPage(
          place: faculty,
          origin: library.point,
          originAt: DateTime.now().subtract(const Duration(seconds: 15)),
          location: service,
          onDirections: (walk) => askedForStart = walk == null,
          onView: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RouteLineLayer), findsNothing);
    await press(tester, 'Directions');
    expect(askedForStart, isTrue);
    expect(service.requests, 0);
  });

  for (final gps in [true, false]) {
    testWidgets(
      'Details calculates and hands over a real route with GPS = $gps',
      (tester) async {
        phone(tester);
        final service = _Location();
        RouteSession? selected;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: LocationDetailsPage(
              place: faculty,
              location: service,
              onDirections: (walk) => selected = walk,
              onView: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(service.requests, 0);
        expect(find.byType(TileLayer), findsNothing);
        expect(find.byType(PolygonLayer), findsOneWidget);
        await press(tester, 'Choose starting point');
        if (gps) {
          await press(tester, 'My location');
        } else {
          await press(tester, 'Choose a campus start');
          await press(tester, library.name);
        }
        expect(find.text('316 m'), findsOneWidget);
        expect(find.text('5 min'), findsOneWidget);
        expect(find.byType(RouteLineLayer), findsOneWidget);
        await press(tester, 'Directions');
        expect(selected!.route.origin, library.point);
        expect(selected!.route.destination, faculty.point);
        expect(selected!.live, gps);
        expect(service.requests, gps ? 1 : 0);
      },
    );
  }

  testWidgets(
    'Nearby fix is reused and a landmark does not trigger new GPS access',
    (tester) async {
      phone(tester, size: const Size(320, 600));
      final service = _Location();
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: LocationDetailsPage(
            place: ksajsLocations.firstWhere((p) => p.id == 'TCER'),
            origin: faculty.point,
            location: service,
            onView: () => tapped = true,
            onDirections: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('316 m'), findsOneWidget);
      await press(tester, 'View landmark on map');
      expect(tapped, isTrue);
      expect(service.requests, 0);
    },
  );

  testWidgets(
    'Offline map draws roads and retains directions without requesting tiles',
    (tester) async {
      phone(tester);
      final network = await WalkNetwork.forCampus(Campus.ksajs);
      final route = network.route(library.point, faculty.point);
      final controller = MapController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpenCampusLayer(
              campus: Campus.ksajs,
              controller: controller,
              offline: true,
              satellite: false,
              selected: faculty,
              initialCenter: faculty.point,
              initialZoom: 16.0,
              position: null,
              onPin: (_) {},
              onBackgroundTap: () {},
              route: route,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TileLayer), findsNothing);
      expect(find.byType(LocalCampusLayer), findsOneWidget);
      expect(find.byType(RouteLineLayer), findsOneWidget);
      expect(find.textContaining('Offline ·'), findsOneWidget);
      expect(find.byType(PolygonLayer), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
