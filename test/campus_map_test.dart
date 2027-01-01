import 'dart:async';
import 'package:upsi_campus_navigation/features/directions/travel_mode.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart'
    as platform;
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/data/ksajs_locations.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/features/directions/walk_network.dart';
import 'package:upsi_campus_navigation/features/directions/drive_network.dart';
import 'package:upsi_campus_navigation/data/ksas_locations.dart';
import 'package:upsi_campus_navigation/features/home/home_page.dart';
import 'package:upsi_campus_navigation/features/map/campus_map.dart';
import 'package:upsi_campus_navigation/features/map/campus_map_page.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';
import 'package:upsi_campus_navigation/features/nearby/location_service.dart';

// Only the native Android view is replaced. The Dart GoogleMap configuration,
// controls, navigation, marker callbacks and location state are exercised.
class _TestMaps extends platform.GoogleMapsFlutterPlatform {
  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required platform.MapWidgetConfiguration widgetConfiguration,
    platform.MapConfiguration mapConfiguration =
        const platform.MapConfiguration(),
    platform.MapObjects mapObjects = const platform.MapObjects(),
  }) => const SizedBox.expand();
}

class _TestLocation extends LocationService {
  LocationProblem? problem;
  final fixes = StreamController<Coordinates>.broadcast();
  int requests = 0;
  Completer<Coordinates>? pending;
  bool emulator = false;
  Coordinates? simulatedFix;
  @override
  Future<bool> isEmulator() async => emulator;

  @override
  Future<LocationFix> current() async {
    requests++;
    if (pending != null) return LocationFix(await pending!.future);
    if (problem != null) throw problem!;
    final place = ksajsLocations.firstWhere((p) => p.id == 'PTB');
    return LocationFix(
      simulatedFix ?? (latitude: place.latitude, longitude: place.longitude),
    );
  }

  @override
  Stream<LocationFix> updates() => fixes.stream.map(LocationFix.new);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('upsi/maps');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _TestLocation location;

  setUpAll(() async {
    await WalkNetwork.forCampus(Campus.ksajs);
    await WalkNetwork.forCampus(Campus.ksas);
    await DriveNetwork.load();
    await DriveNetwork.load(mode: TravelMode.motorcycle);
  });

  setUp(() {
    final original = platform.GoogleMapsFlutterPlatform.instance;
    platform.GoogleMapsFlutterPlatform.instance = _TestMaps();
    location = _TestLocation();
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'isConfigured');
      return true;
    });
    addTearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      platform.GoogleMapsFlutterPlatform.instance = original;
      await location.fixes.close();
    });
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomePage(map: CampusMap(location: location)),
      ),
    );
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(find.byType(CampusMapPage), findsOneWidget);
  }

  google.GoogleMap map(WidgetTester tester) =>
      tester.widget<google.GoogleMap>(find.byType(google.GoogleMap));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  test(
    'FBK keeps its own pin and the library still groups shared destinations',
    () {
      final campusPins = pinsFor(Campus.ksajs);
      expect(campusPins.length, greaterThan(30));
      expect(
        campusPins.values.expand((places) => places),
        unorderedEquals(ksajsLocations),
      );
      final shared = campusPins.values.where((places) => places.length > 1);
      expect(
        shared.map((places) => places.map((p) => p.id).toSet()),
        contains(containsAll(['PTB', 'TCER'])),
      );
      final fbk = ksajsLocations.singleWhere((p) => p.id == 'FBK');
      expect(campusPins[fbk.point], [fbk]);
      expect(
        campusPins.values.expand((places) => places).map((p) => p.id),
        isNot(contains('P-FBK')),
      );
    },
  );

  testWidgets('Cafe KHAR directions keep the cafe marker from Hentian KHAR', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.byType(BackButton));
    await tap(tester, find.byKey(const ValueKey(Campus.ksas)));
    await tap(tester, find.text('Campus Map'));
    await tap(tester, find.text('Search on map'));
    await tester.enterText(find.byType(TextField), 'cafe khar');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Kafe Kolej Harun Aminurrashid'));
    expect(find.text('ESTIMATED PIN'), findsOneWidget);
    await tap(tester, find.text('Directions'));
    await tap(tester, find.text('Choose a campus start'));
    await tester.enterText(find.byType(TextField), 'BUS-KHAR');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Hentian KHAR'));
    expect(
      map(tester).markers.singleWhere((m) => m.zIndexInt == 2).position,
      const google.LatLng(3.72210, 101.52069),
    );
    expect(map(tester).polylines, isNotEmpty);
    expect(location.requests, 0);
  });

  testWidgets(
    'KSAS overview and walking to a restricted college keep the selected pin',
    (tester) async {
      await open(tester);
      await tap(tester, find.byType(BackButton));
      await tap(tester, find.byKey(const ValueKey(Campus.ksas)));
      await tap(tester, find.text('Campus Map'));
      final campusMap = map(tester);
      expect(
        campusMap.initialCameraPosition.target.latitude,
        greaterThan(3.71),
      );
      expect(
        campusMap.markers.every((m) => m.position.latitude > 3.71),
        isTrue,
      );
      await tap(tester, find.text('Search on map'));
      await tester.enterText(find.byType(TextField), 'KAB blok D');
      await tester.pumpAndSettle();
      await tap(tester, find.text('KAB · Blok D'));
      expect(find.text('ESTIMATED PIN'), findsOneWidget);
      await tap(tester, find.text('Directions'));
      expect(find.textContaining('Authorised access only'), findsOneWidget);
      await tap(tester, find.text('Choose a campus start'));
      await tester.enterText(find.byType(TextField), 'Blok 8');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Blok 8 · FPM'));
      expect(find.textContaining('Authorised access only'), findsOneWidget);
      expect(
        map(tester).markers.singleWhere((m) => m.zIndexInt == 2).position,
        const google.LatLng(3.72189, 101.51742),
      );
      expect(map(tester).polylines, isNotEmpty);
      expect(location.requests, 0);
    },
  );

  testWidgets(
    'KSAJS destination accepts a KSAS start, shows driving steps and restores the pin',
    (tester) async {
      await open(tester);
      await tap(tester, find.text('Search on map'));
      await tester.enterText(find.byType(TextField), 'FKMT');
      await tester.pumpAndSettle();
      await tap(tester, find.text(ksajsLocations.first.name));
      await tap(tester, find.text('Directions'));
      await tap(tester, find.text('Choose a campus start'));
      await tap(tester, find.byKey(const ValueKey(Campus.ksas)));
      await tester.enterText(find.byType(TextField), 'Blok 8');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Blok 8 · FPM'));
      expect(find.text('Inter-campus drive'), findsOneWidget);
      expect(find.textContaining('min drive'), findsOneWidget);
      final line = map(
        tester,
      ).polylines.singleWhere((p) => p.polylineId.value == 'drive');
      expect(line.points.first.latitude, greaterThan(3.71));
      expect(line.points.last.latitude, lessThan(3.69));
      await tap(tester, find.text('Steps'));
      expect(find.text('Driving directions'), findsOneWidget);
      expect(find.textContaining('Lebuhraya Proton City'), findsWidgets);
      await tap(tester, find.byTooltip('Close'));
      await tap(tester, find.text('Start preview'));
      await tap(tester, find.text('Next step'));
      expect(find.textContaining('Preview · 2/'), findsOneWidget);
      await tap(tester, find.text('End'));
      expect(map(tester).polylines, isEmpty);
      expect(location.requests, 0);
      expect(find.text(ksajsLocations.first.name), findsOneWidget);
    },
  );

  testWidgets('Search another campus on the map and drive there from GPS', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('Search on map'));
    await tap(tester, find.byKey(const ValueKey(Campus.ksas)));
    await tester.enterText(find.byType(TextField), 'Blok 8');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Blok 8 · FPM'));
    expect(
      map(tester).markers.every((m) => m.position.latitude > 3.71),
      isTrue,
    );
    await tap(tester, find.text('Directions'));
    await tap(tester, find.text('My location'));
    expect(find.text('Inter-campus drive'), findsOneWidget);
    await tap(tester, find.text('Start'));
    expect(find.text('Driving navigation'), findsOneWidget);
    final target = ksasLocations.singleWhere((p) => p.id == 'B8');
    location.fixes.add((
      latitude: target.latitude,
      longitude: target.longitude,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
    await tap(tester, find.text('Done'));
    await tap(tester, find.byTooltip('Back to campus'));
    expect(find.text(Campus.ksas.title), findsOneWidget);
    expect(location.fixes.hasListener, isFalse);
  });

  test(
    'Open map remains available if Android map configuration fails',
    () async {
      messenger.setMockMethodCallHandler(channel, null);
      expect(await const CampusMap().googleConfigured(), isFalse);
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'config'),
      );
      expect(await const CampusMap().googleConfigured(), isFalse);
    },
  );

  test('An empty Android key selects the open map provider', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    expect(await const CampusMap().googleConfigured(), isFalse);
  });

  testWidgets('Home opens one in-app Google map, switches layers and returns', (
    tester,
  ) async {
    await open(tester);
    expect(map(tester).mapType, google.MapType.normal);
    expect(map(tester).mapToolbarEnabled, isFalse);
    expect(map(tester).myLocationEnabled, isFalse);
    expect(
      map(tester).markers,
      hasLength(
        visiblePins(
          Campus.ksajs,
          map(tester).initialCameraPosition.zoom,
          null,
        ).length,
      ),
    );
    expect(map(tester).markers.every((m) => m.consumeTapEvents), isTrue);
    expect(location.requests, 0);
    await tap(tester, find.text('Satellite'));
    expect(map(tester).mapType, google.MapType.hybrid);
    await tap(tester, find.text('Map'));
    expect(map(tester).mapType, google.MapType.normal);
    await tap(tester, find.byType(BackButton));
    expect(find.byType(CampusMapPage), findsNothing);
    expect(find.text('Campus Map'), findsOneWidget);
  });

  testWidgets(
    'View on map opens the selected pin and back restores the details',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const HomePage()),
      );
      await tester.ensureVisible(find.text('Search Destination'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Search Destination').hitTestable());
      await tester.enterText(find.byType(TextField), 'Tuanku Bainun');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Tuanku Bainun Library'));
      await tap(tester, find.text('View on map'));
      final library = ksajsLocations.firstWhere((p) => p.id == 'PTB');
      expect(
        map(tester).initialCameraPosition.target,
        google.LatLng(library.latitude, library.longitude),
      );
      expect(find.text(library.name), findsOneWidget);
      await tap(tester, find.byType(BackButton));
      expect(find.text('Location details'), findsOneWidget);
    },
  );

  testWidgets(
    'Shared pin, details, search and campus reset reuse the same screen',
    (tester) async {
      await open(tester, size: const Size(320, 640));
      map(tester).markers.firstWhere((m) => m.markerId.value == 'PTB').onTap!();
      await tester.pumpAndSettle();
      expect(find.textContaining('Places '), findsOneWidget);
      await tap(tester, find.text('T’cer Cafe'));
      expect(find.text('NEARBY LANDMARK'), findsOneWidget);
      await tap(tester, find.text('T’cer Cafe'));
      await tap(tester, find.text('Center on pin'));
      final mapBounds = tester.getRect(find.byType(google.GoogleMap));
      await tap(tester, find.text('Search on map'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 295);
      await tester.enterText(find.byType(TextField), 'FKMT');
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(google.GoogleMap)), mapBounds);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final faculty = ksajsLocations.firstWhere((p) => p.id == 'FKMT');
      await tap(tester, find.text(faculty.name));
      expect(find.text(faculty.name), findsOneWidget);
      expect(find.byType(CampusMapPage, skipOffstage: false), findsOneWidget);
      expect(
        map(tester).markers.singleWhere((m) => m.zIndexInt == 2).markerId.value,
        'FKMT',
      );
      await tap(tester, find.byTooltip('Back to campus'));
      expect(find.text(Campus.ksajs.title), findsOneWidget);
    },
  );

  testWidgets(
    'Directions from search previews a walk with no GPS, and back clears the route',
    (tester) async {
      await open(tester, size: const Size(320, 640));
      await tap(tester, find.byType(BackButton));
      await tester.ensureVisible(find.text('Search Destination'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Search Destination').hitTestable());
      await tester.enterText(find.byType(TextField), 'FKMT');
      await tester.pumpAndSettle();
      await tap(tester, find.text(ksajsLocations.first.name));
      await tap(tester, find.text('Directions'));
      await tap(tester, find.text('Choose a campus start'));
      await tester.ensureVisible(find.text('Tuanku Bainun Library'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Tuanku Bainun Library'));
      expect(find.text('Route to Destination'), findsOneWidget);
      expect(map(tester).polylines, hasLength(3));
      expect(
        map(tester).polylines
            .singleWhere((line) => line.polylineId.value == 'walk')
            .points
            .length,
        greaterThan(2),
      );
      expect(map(tester).markers, hasLength(2));
      expect(find.textContaining('min walk'), findsOneWidget);
      await tap(tester, find.byTooltip('Satellite'));
      expect(map(tester).mapType, google.MapType.hybrid);
      expect(map(tester).polylines, hasLength(3));
      await tap(tester, find.text('Steps'));
      expect(find.text('Walking steps'), findsOneWidget);
      await tap(tester, find.byTooltip('Close'));
      await tap(tester, find.text('Start preview'));
      await tap(tester, find.text('Next step'));
      expect(find.textContaining('Preview · 2/'), findsOneWidget);
      expect(location.requests, 0);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(map(tester).polylines, isEmpty);
      expect(find.text('Directions'), findsOneWidget);
    },
  );

  testWidgets(
    'GPS routing retries denied permission, starts and finishes near FKMT',
    (tester) async {
      await open(tester);
      map(
        tester,
      ).markers.firstWhere((m) => m.markerId.value == 'FKMT').onTap!();
      await tester.pumpAndSettle();
      if (find.text('Places in this area').evaluate().isNotEmpty) {
        await tap(tester, find.text(ksajsLocations.first.name));
      }
      await tap(tester, find.text('Directions'));
      location.problem = LocationProblem.denied;
      await tap(tester, find.text('My location'));
      expect(find.text(LocationProblem.denied.message), findsOneWidget);
      location.problem = null;
      await tap(tester, find.text('My location'));
      expect(location.fixes.hasListener, isTrue);
      await tap(tester, find.text('Cancel'));
      expect(location.fixes.hasListener, isFalse);
      await tap(tester, find.text('Directions'));
      await tap(tester, find.text('My location'));
      await tap(tester, find.text('Start'));
      expect(find.text('Walking navigation'), findsOneWidget);
      final faculty = ksajsLocations.first;
      location.fixes.add((
        latitude: faculty.latitude,
        longitude: faculty.longitude,
      ));
      await tester.pumpAndSettle();
      expect(find.text('You are near the destination pin'), findsOneWidget);
      await tap(tester, find.text('Done'));
      expect(map(tester).polylines, isEmpty);
      expect(location.fixes.hasListener, isFalse);
    },
  );

  testWidgets(
    'Emulator labels an off-campus fix and follows a new campus fix',
    (tester) async {
      location.emulator = true;
      location.simulatedFix = (latitude: 37.422, longitude: -122.084);
      await open(tester);
      await tap(tester, find.byTooltip('My location'));
      expect(find.text('EMULATOR GPS'), findsOneWidget);
      expect(find.textContaining('Extended controls'), findsOneWidget);
      location.fixes.add((latitude: 3.722639, longitude: 101.525277));
      await tester.pumpAndSettle();
      expect(find.textContaining('Extended controls'), findsNothing);
      expect(find.text('Simulated location'), findsOneWidget);
      await tap(tester, find.byTooltip('Back to campus'));
      expect(find.text('Simulated location'), findsNothing);
      expect(find.text(Campus.ksas.title), findsOneWidget);
    },
  );

  testWidgets('GPS permission, retry, distance updates and cleanup on back', (
    tester,
  ) async {
    await open(tester);
    location.problem = LocationProblem.denied;
    await tap(tester, find.byTooltip('My location'));
    expect(find.text(LocationProblem.denied.message), findsOneWidget);
    expect(map(tester).myLocationEnabled, isFalse);
    location.problem = null;
    await tap(tester, find.text('Try again'));
    expect(map(tester).myLocationEnabled, isFalse);
    expect(
      map(tester).circles.single.center.latitude,
      closeTo(3.6841837, 0.0001),
    );
    expect(find.text('You are here'), findsOneWidget);
    expect(location.fixes.hasListener, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(location.fixes.hasListener, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(location.fixes.hasListener, isTrue);
    await tap(tester, find.text('Places'));
    await tap(tester, find.text('Tuanku Bainun Library'));
    expect(find.text('0 m · straight-line distance'), findsOneWidget);
    location.fixes.add((latitude: 3.6879451, longitude: 101.5259188));
    await tester.pumpAndSettle();
    expect(find.text('0 m · straight-line distance'), findsNothing);
    expect(find.textContaining('straight-line distance'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(location.fixes.hasListener, isFalse);
  });

  testWidgets('Late GPS response does not replace a newer pin selection', (
    tester,
  ) async {
    await open(tester);
    location.pending = Completer<Coordinates>();
    await tester.tap(find.byTooltip('My location'));
    await tester.pump();
    expect(location.requests, 1);
    await tester.tap(find.text('Search on map'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'FKMT');
    await tester.pump(const Duration(milliseconds: 300));
    await tap(tester, find.text(ksajsLocations.first.name));
    location.pending!.complete((latitude: 3.722639, longitude: 101.525277));
    await tester.pumpAndSettle();
    expect(find.text(ksajsLocations.first.name), findsOneWidget);
    expect(find.text('Directions'), findsOneWidget);
    expect(location.fixes.hasListener, isFalse);
  });

  testWidgets('Zoom cancels a pending GPS camera change', (tester) async {
    await open(tester);
    location.pending = Completer<Coordinates>();
    await tester.tap(find.byTooltip('My location'));
    await tester.pump();
    await tester.tap(find.byTooltip('Zoom in'));
    location.pending!.complete((latitude: 3.722639, longitude: 101.525277));
    await tester.pumpAndSettle();
    expect(location.fixes.hasListener, isFalse);
    expect(map(tester).circles, isEmpty);
  });

  testWidgets(
    'Choose motorcycle in route planning and preview the correct mode',
    (tester) async {
      await open(tester);
      await tap(tester, find.text('Search on map'));
      await tester.enterText(find.byType(TextField), 'FKMT');
      await tester.pumpAndSettle();
      await tap(tester, find.text(ksajsLocations.first.name));
      await tap(tester, find.text('Directions'));
      await tap(tester, find.byType(DropdownButtonFormField<TravelMode>));
      await tap(tester, find.text('Motorcycle').last);
      await tester.ensureVisible(find.text('Choose a campus start'));
      await tap(tester, find.text('Choose a campus start'));
      await tester.enterText(find.byType(TextField), 'PTB');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Tuanku Bainun Library'));
      expect(find.text('Motorcycle route'), findsOneWidget);
      expect(find.textContaining('min motorcycle'), findsOneWidget);
    },
  );

  testWidgets('A landscape map keeps zoom and directions accessible', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 320);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CampusMapPage(
          googleConfigured: true,
          initialPlace: ksajsLocations.first,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Zoom in').hitTestable(), findsOneWidget);
    expect(find.text('Directions').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
