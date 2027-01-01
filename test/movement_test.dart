import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/data/ksajs_locations.dart';
import 'package:upsi_campus_navigation/data/ksas_locations.dart';
import 'package:upsi_campus_navigation/features/directions/campus_route.dart';
import 'package:upsi_campus_navigation/features/directions/drive_network.dart';
import 'package:upsi_campus_navigation/features/directions/directions_panel.dart';
import 'package:upsi_campus_navigation/features/directions/route_network.dart';
import 'package:upsi_campus_navigation/features/directions/route_planner.dart';
import 'package:upsi_campus_navigation/features/directions/route_session.dart';
import 'package:upsi_campus_navigation/features/directions/travel_heading.dart';
import 'package:upsi_campus_navigation/features/directions/walk_network.dart';
import 'package:upsi_campus_navigation/features/map/campus_map_page.dart';
import 'package:upsi_campus_navigation/features/map/local_campus_layer.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';
import 'package:upsi_campus_navigation/features/map/open_campus_layer.dart';
import 'package:upsi_campus_navigation/features/map/travel_marker.dart';
import 'package:upsi_campus_navigation/features/nearby/location_service.dart';

final library = ksajsLocations.singleWhere((p) => p.id == 'PTB');
final faculty = ksajsLocations.singleWhere((p) => p.id == 'FKMT');
final block = ksasLocations.singleWhere((p) => p.id == 'B8');

class _Gps extends LocationService {
  final stream = StreamController<LocationFix>.broadcast();
  int requests = 0;
  DateTime? firstTime;
  @override
  Future<bool> isEmulator() async => false;

  @override
  Future<LocationFix> current() async {
    requests++;
    return LocationFix(
      (latitude: library.latitude, longitude: library.longitude),
      accuracy: 4,
      time: firstTime,
    );
  }

  @override
  Stream<LocationFix> updates() => stream.stream;

  void push(LatLng p, {double accuracy = 3}) => stream.add(
    LocationFix((
      latitude: p.latitude,
      longitude: p.longitude,
    ), accuracy: accuracy),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await WalkNetwork.forCampus(Campus.ksajs);
    await DriveNetwork.load();
    await CampusShapes.load(Campus.ksajs);
    await CampusShapes.load(Campus.ksajs, intercampus: true);
  });

  test(
    'Heading waits for movement, ignores jitter and crosses north smoothly',
    () {
      final heading = TravelHeading()..reset(const LatLng(3.68, 101.52));
      heading.add(const LatLng(3.68, 101.52002));
      expect(heading.degrees, isNull);
      heading.add(const LatLng(3.68, 101.52006));
      expect(heading.degrees, closeTo(90, 0.1));
      heading.add(const LatLng(3.68001, 101.52007));
      expect(heading.degrees, closeTo(90, 0.1));
      heading.add(const LatLng(3.6799, 101.52006));
      expect(heading.degrees, closeTo(180, 0.1));
      heading.add(const LatLng(3.6799, 101.52009), course: 75);
      expect(heading.degrees, 75);
      expect(angleChange(358, 2), 4);
      expect(angleChange(2, 358), -4);
      heading.reset();
      expect(heading.degrees, isNull);
    },
  );

  test(
    'A remote GPS origin without internet cannot create an invented route',
    () async {
      await expectLater(
        routeTo(
          origin: const LatLng(6.12, 102.25),
          destination: faculty,
          lookup: (_, _) async => throw RouteProblem.connection,
        ),
        throwsA(RouteProblem.connection),
      );
    },
  );

  for (final start in [library, block]) {
    test(
      'Rehearsal from ${start.id} advances, pauses and ends without GPS',
      () async {
        final session = await routeTo(
          destination: faculty,
          origin: start.point,
          start: start,
        );
        session.beginSimulation();
        final demo = session.simulation!;
        expect(session.live, isFalse);
        expect(demo.point, start.point);
        expect(session.previewPoint, isNull);
        session.advanceSimulation();
        final distance = session.remaining;
        expect(distance, lessThan(session.route.length));
        demo.paused = true;
        session.advanceSimulation();
        session.previewStep(0);
        session.update(faculty.point);
        expect(session.remaining, distance);
        demo.paused = false;
        for (var i = 0; i < 500 && !session.finished; i++) {
          session.advanceSimulation();
          expect(demo.point.latitude.isFinite, isTrue);
          expect(demo.bearing, inInclusiveRange(0, 360));
        }
        expect(session.finished, isTrue);
        expect(session.remaining, 0);
        expect(
          demo.point,
          session.route.driving ? session.route.path.last : faculty.point,
        );
      },
    );
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<_Gps> open(WidgetTester t, {bool small = false}) async {
    final gps = _Gps();
    addTearDown(gps.stream.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = small ? const Size(320, 600) : const Size(390, 844);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CampusMapPage(
          googleConfigured: false,
          initialPlace: faculty,
          location: gps,
        ),
      ),
    );
    await tap(t, find.byTooltip('Use offline map'));
    expect(find.byType(TileLayer), findsNothing);
    await tap(t, find.text('Directions'));
    return gps;
  }

  OpenCampusLayer map(WidgetTester t) => t.widget(find.byType(OpenCampusLayer));
  RouteSession session(WidgetTester t) =>
      t.widget<DirectionsPanel>(find.byType(DirectionsPanel)).session;

  testWidgets('Offline survives Satellite and return to street map', (t) async {
    await open(t);
    await tap(t, find.byTooltip('Close'));
    await tap(t, find.text('Satellite'));
    expect(map(t).offline, isTrue);
    expect(map(t).satellite, isTrue);
    map(t).controller.move(library.point, 12);
    await t.pumpAndSettle();
    expect(find.byType(TileLayer), findsNothing);
    await tap(t, find.text('Offline'));
    expect(map(t).offline, isTrue);
    expect(map(t).satellite, isFalse);
    expect(find.byType(TileLayer), findsNothing);
  });

  testWidgets('Every accurate GPS fix gets its own signal timeout', (t) async {
    final gps = await open(t);
    await tap(t, find.byTooltip('Close'));
    gps.firstTime = DateTime.now().subtract(const Duration(seconds: 8));
    await tap(t, find.byTooltip('My location'));
    expect(find.text('Estimated accuracy ±4 m'), findsOneWidget);
    gps.push(faculty.point);
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 3));
    expect(map(t).position, faculty.point);
    expect(find.text('Waiting for accurate GPS'), findsNothing);
    await t.pump(const Duration(seconds: 8));
    expect(find.text('Waiting for accurate GPS'), findsOneWidget);
  });

  testWidgets('GPS age includes the time before My location received the fix', (
    t,
  ) async {
    final gps = await open(t);
    await tap(t, find.byTooltip('Close'));
    gps.firstTime = DateTime.now().subtract(const Duration(seconds: 8));
    await tap(t, find.byTooltip('My location'));
    await t.pump(const Duration(seconds: 3));
    expect(map(t).position, isNull);
    expect(find.text('Waiting for accurate GPS'), findsOneWidget);
  });

  testWidgets('Live guidance resumes when GPS returns to a known path', (
    t,
  ) async {
    final gps = await open(t);
    await tap(t, find.text('My location'));
    await tap(t, find.text('Start'));
    final nav = session(t);
    gps.push(const LatLng(3.692, 101.540));
    await t.pumpAndSettle();
    expect(nav.offRoute, isTrue);
    expect(find.text('Off route · return to a mapped path'), findsOneWidget);
    expect(gps.stream.hasListener, isTrue);
    gps.push(library.point);
    await t.pumpAndSettle();
    expect(session(t), same(nav));
    expect(nav.offRoute, isFalse);
    gps.push(faculty.point);
    await t.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets(
    'A silent GPS stream expires and recovers without a second request',
    (t) async {
      final gps = await open(t);
      await tap(t, find.byTooltip('Close'));
      await tap(t, find.byTooltip('My location'));
      expect(map(t).position, library.point);
      await t.pump(const Duration(seconds: 11));
      expect(find.text('Waiting for accurate GPS'), findsOneWidget);
      expect(map(t).position, isNull);
      gps.push(faculty.point);
      await t.pumpAndSettle();
      expect(map(t).position, faculty.point);
      expect(find.text('Waiting for accurate GPS'), findsNothing);
      expect(gps.requests, 1);
    },
  );

  testWidgets(
    'Offline GPS follows motion, ignores weak fixes, handles drag, overview and recenter',
    (t) async {
      final gps = await open(t);
      await tap(t, find.text('My location'));
      await tap(t, find.text('Start'));
      final s = session(t);
      final controller = map(t).controller;
      expect(gps.stream.hasListener, isTrue);
      expect(controller.camera.center, library.point);
      expect(map(t).bearing, isNull);
      gps.push(faculty.point, accuracy: 110);
      await t.pumpAndSettle();
      expect(find.text('Waiting for accurate GPS'), findsOneWidget);
      expect(s.finished, isFalse);
      expect(map(t).position, library.point);
      final point = s.route.path.firstWhere(
        (p) => metres(library.point, p) > 20,
      );
      gps.push(point);
      await t.pump();
      await t.pumpAndSettle();
      final course = travelBearing(library.point, point) % 360;
      expect(map(t).bearing, closeTo(course, 0.01));
      expect(metres(controller.camera.center, point), lessThan(0.01));
      expect(
        angleChange(controller.camera.rotation, -course),
        closeTo(0, 0.01),
      );
      expect(s.progress, greaterThan(10));
      expect(find.byType(TravelMarker), findsOneWidget);
      await t.drag(find.byType(FlutterMap), const Offset(-100, 30));
      await t.pumpAndSettle();
      expect(s.follow, isFalse);
      final pan = controller.camera.center;
      final next = s.route.path.firstWhere(
        (p) => metres(library.point, p) > 85,
      );
      gps.push(next);
      await t.pumpAndSettle();
      expect(map(t).position, next);
      expect(controller.camera.center, pan);
      await tap(t, find.byTooltip('Route overview'));
      expect(controller.camera.rotation, 0);
      await tap(t, find.text('Recenter'));
      expect(s.follow, isTrue);
      expect(controller.camera.center, next);
      expect(
        angleChange(controller.camera.rotation, -map(t).bearing!),
        closeTo(0, 0.01),
      );
      gps.push(faculty.point);
      await t.pumpAndSettle();
      await tap(t, find.text('Done'));
      expect(gps.stream.hasListener, isFalse);
      expect(controller.camera.rotation, 0);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Small screen simulation plays and pauses independently of phone location',
    (t) async {
      final gps = await open(t, small: true);
      await tap(t, find.text('Choose a campus start'));
      await tap(t, find.text(library.name));
      await tap(t, find.text('Simulate trip'));
      expect(find.text('Simulation · Walk'), findsOneWidget);
      final demo = session(t).simulation!;
      await t.pump(const Duration(seconds: 1));
      expect(demo.distance, greaterThan(0));
      expect(map(t).simulated, isTrue);
      expect(gps.requests, 0);
      expect(gps.stream.hasListener, isFalse);
      await t.tap(find.byTooltip('Pause simulation'));
      await t.pumpAndSettle();
      final distance = demo.distance;
      await t.pump(const Duration(seconds: 2));
      expect(demo.distance, distance);
      expect(find.text('Simulation paused'), findsOneWidget);
      // Advance the fake clock by one tick instead of settling the entire trip.
      await t.tap(find.byTooltip('Resume simulation'));
      await t.pump(const Duration(milliseconds: 600));
      expect(demo.distance, greaterThan(distance));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final paused = demo.distance;
      await t.pump(const Duration(seconds: 1));
      expect(demo.distance, paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump(const Duration(milliseconds: 600));
      expect(demo.distance, greaterThan(paused));
      await t.tap(find.text('End'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 1));
      expect(map(t).position, isNull);
      expect(map(t).route, isNull);
      expect(map(t).controller.camera.rotation, 0);
      expect(t.takeException(), isNull);
    },
  );
}
