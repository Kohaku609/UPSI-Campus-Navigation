import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/core/campus_place.dart';
import 'package:upsi_campus_navigation/data/campus_locations.dart';
import 'package:upsi_campus_navigation/features/directions/route_network.dart';
import 'package:upsi_campus_navigation/features/directions/walk_network.dart';
import 'package:upsi_campus_navigation/features/directions/campus_route.dart';
import 'package:upsi_campus_navigation/features/home/home_page.dart';
import 'package:upsi_campus_navigation/features/map/local_campus_layer.dart';
import 'package:upsi_campus_navigation/features/map/campus_geometry.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';
import 'package:upsi_campus_navigation/features/map/open_campus_layer.dart';
import 'package:upsi_campus_navigation/features/nearby/location_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final old = locationsFor(Campus.ksajs);
  final current = locationsFor(Campus.ksas);
  CampusPlace destination(String id) => current.singleWhere((p) => p.id == id);

  test(
    'Pins are in the selected area and clusters preserve the whole directory',
    () {
      final all = [...old, ...current];
      expect(all.map((p) => p.id).toSet(), hasLength(all.length));
      for (final c in Campus.values) {
        final places = locationsFor(c);
        for (final p in places) {
          expect(p.campus, c);
          expect(
            p.latitude,
            c == Campus.ksajs
                ? inInclusiveRange(3.681, 3.689)
                : inInclusiveRange(3.716, 3.731),
          );
          expect(p.longitude, inInclusiveRange(101.515, 101.544));
          if (p.collegeAccess) expect(p.campus, Campus.ksas);
          if (p.source == PinSource.complex) {
            expect(pinsFor(c)[p.point]!.length, greaterThan(1));
          }
        }
        for (final zoom in [13.0, 16.0, 18.0, 20.0]) {
          final pins = visiblePins(c, zoom, places.last);
          expect(pins.values.expand((v) => v), unorderedEquals(places));
          expect(pins[places.last.point], contains(places.last));
        }
        expect(
          nearestFacilities((
            latitude: 3.722,
            longitude: 101.524,
          ), campus: c).every((r) => r.place.campus == c),
          isTrue,
        );
      }
      final tadahan = old.where((p) => p.name.startsWith('Tadahan')).toList();
      expect(tadahan, hasLength(2));
      expect(
        tadahan.firstWhere((p) => p.id == 'TU').latitude,
        greaterThan(tadahan.firstWhere((p) => p.id == 'TS').latitude),
      );
    },
  );

  test(
    'Cafe KHAR has a separate pin and approach from the stop and college',
    () async {
      final cafe = destination('KAFE-KHAR');
      for (final query in ['cafe khar', 'Kafe KHAR', 'kafeteria KHAR']) {
        expect(current.where((p) => p.matches(query)).single, cafe);
      }
      expect(pinsFor(Campus.ksas)[cafe.point], [cafe]);
      expect(cafe.source, PinSource.estimate);
      expect(metres(cafe.point, destination('DKHAR').point), lessThan(50));
      final graph = await WalkNetwork.forCampus(Campus.ksas);
      for (final id in ['KHAR', 'BUS-KHAR', 'B8']) {
        final start = destination(id);
        final walk = graph.route(start.point, cafe.point);
        expect(walk.destination, cafe.point);
        expect(walk.steps.last.start, cafe.point);
        expect(metres(walk.path.last, cafe.point), lessThan(10));
        expect(walk.names, isNot(contains('KAB / KZ')));
      }
    },
  );

  test('Polis Bantuan is searchable and included in Nearby on each campus', () {
    for (final c in Campus.values) {
      final entries = locationsFor(c);
      final office = entries.singleWhere((p) => p.matches('polis bantuan'));
      expect(office.id, 'PB-${c.code}');
      expect(office.matches('auxiliary police'), isTrue);
      expect(office.matches('bahagian keselamatan'), isTrue);
      expect(office.category, Category.office);
      expect(office.approximate, isTrue);
      expect(
        nearestFacilities((
          latitude: office.latitude,
          longitude: office.longitude,
        ), campus: c).map((r) => r.place),
        contains(office),
      );
      if (c == Campus.ksajs) {
        expect(office.source, PinSource.landmark);
        expect(office.point, entries.singleWhere((p) => p.id == 'EAST').point);
      } else {
        expect(office.source, PinSource.estimate);
        expect(metres(office.point, destination('DKP').point), lessThan(200));
        expect(metres(office.point, destination('KAWAD').point), lessThan(250));
      }
    }
  });

  test(
    'Satellite overlay draws building outlines and roads for both campuses',
    () async {
      final shapes = await CampusGeometry.load();
      expect(shapes.mainRoads, isNotEmpty);
      expect(
        shapes.mainRoads.every(
          (i) => i >= 0 && i < shapes.features('street').length,
        ),
        isTrue,
      );
      for (final site in [old.first, destination('PB-KSAS')]) {
        expect(
          shapes
              .features('building')
              .any((p) => p.any((pt) => metres(pt, site.point) < 65)),
          isTrue,
        );
        expect(
          shapes
              .features('street')
              .followedBy(shapes.features('path'))
              .any((p) => p.any((pt) => metres(pt, site.point) < 95)),
          isTrue,
        );
      }
    },
  );

  test('Block names match exactly across numeric and lettered series', () {
    final points = <Object>{};
    for (var i = 1; i <= 10; i++) {
      final p = destination('B$i');
      expect(p.matches('blok $i'), isTrue);
      expect(p.matches('Block$i'), isTrue);
      expect(points.add(p.point), isTrue);
    }
    expect(destination('B10').matches('Blok 1'), isFalse);
    for (final code in 'ABCD'.split('')) {
      expect(old.singleWhere((p) => p.matches('blok $code')).id, code);
      expect(
        destination('KA-$code').matches('Kompleks Akademik Blok $code'),
        isTrue,
      );
    }
    expect(current.where((p) => p.matches('FKMT')), isEmpty);
    expect(old.where((p) => p.matches('DKP')), isEmpty);
    expect(destination('KAB-D').matches('KAB blok D'), isTrue);
    expect(destination('KZ-A').matches('KZ block B'), isFalse);
  });

  test(
    'Graphs and map geometry are isolated and college walks go through the gate',
    () async {
      final a = await WalkNetwork.forCampus(Campus.ksajs);
      final b = await WalkNetwork.forCampus(Campus.ksas);
      expect(a, same(await WalkNetwork.forCampus(Campus.ksajs)));
      expect(a, isNot(same(b)));
      final block = destination('B8');
      final college = destination('KAB-D');
      expect(college.point, isNot(destination('BUS-KAB').point));
      expect(b.route(block.point, college.point).path, contains(b.collegeGate));
      expect(b.route(block.point, college.point).destination, college.point);
      for (final graph in [a, b]) {
        expect(
          () => graph.route(old.first.point, block.point),
          throwsA(RouteProblem.outside),
        );
      }
      final first = await CampusShapes.load(Campus.ksajs);
      final second = await CampusShapes.load(Campus.ksas);
      expect(first, isNot(same(second)));
      expect(second.areas, isNotEmpty);
      expect(second.roads, isNotEmpty);
    },
  );

  testWidgets(
    'Switch campus on Home, filter blocks, open KSAS details and switch back',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 720);
      addTearDown(tester.view.reset);
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const HomePage()),
      );
      await tap(find.byKey(const ValueKey(Campus.ksas)));
      expect(find.text(Campus.ksas.title), findsOneWidget);
      await tap(find.text('Block'));
      await tester.enterText(find.byType(TextField), 'Blok 8');
      await tester.pumpAndSettle();
      await tap(find.text(destination('B8').name));
      expect(find.text(Campus.ksas.title), findsOneWidget);
      expect(
        tester.widget<LocalCampusLayer>(find.byType(LocalCampusLayer)).campus,
        Campus.ksas,
      );
      await tap(find.text('Choose starting point'));
      await tap(find.text('Choose a campus start'));
      await tester.enterText(find.byType(TextField), 'FKMT');
      await tester.pumpAndSettle();
      expect(find.text('No matching locations'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'DKP');
      await tester.pumpAndSettle();
      expect(find.text(destination('DKP').name), findsOneWidget);
      await tap(find.text(destination('DKP').name));
      expect(find.byType(RouteLineLayer), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey(Campus.ksajs)));
      expect(find.text(Campus.ksajs.title), findsOneWidget);
      expect(find.text(Campus.ksas.title), findsNothing);
    },
  );

  testWidgets('New campus renders an offline route to a restricted college', (
    tester,
  ) async {
    final graph = await WalkNetwork.forCampus(Campus.ksas);
    final d = destination('KZ');
    final route = graph.route(destination('B3').point, d.point);
    final controller = MapController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OpenCampusLayer(
            campus: Campus.ksas,
            controller: controller,
            offline: true,
            satellite: false,
            selected: d,
            initialCenter: d.point,
            initialZoom: 15,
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
    expect(find.byType(RouteLineLayer), findsOneWidget);
    expect(find.byType(PolygonLayer), findsOneWidget);
    expect(
      tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers.last.point,
      d.point,
    );
  });

  if (const bool.fromEnvironment('EXPORT_PINS')) {
    test('Export directory for on-site checks', () {
      final rows = [
        [
          'Kampus',
          'ID',
          'Destinasi',
          'Latitud',
          'Longitud',
          'Rujukan pin',
          'Akses laluan',
          'Semakan di tapak',
          'Latitud semakan',
          'Longitud semakan',
          'Catatan',
        ],
      ];
      for (final c in Campus.values) {
        final places = locationsFor(c);
        for (final p in places) {
          rows.add([
            c.code,
            p.id,
            p.name,
            p.latitude.toString(),
            p.longitude.toString(),
            p.source.label,
            p.collegeAccess ? 'Akses kolej terkawal' : '',
            'Belum disemak',
            '',
            '',
            '',
          ]);
        }
        final bySource = {
          for (final s in PinSource.values)
            s.name: places.where((p) => p.source == s).length,
        };
        debugPrint(
          '${c.code} ${places.length} locations, ${pinsFor(c).length} positions, ${places.map((p) => p.point).toSet().length} stops. $bySource',
        );
      }
      String cell(String s) => '"${s.replaceAll('"', '""')}"';
      final csv = rows.map((r) => r.map(cell).join(',')).join('\r\n');
      File('.work/pins.csv').writeAsStringSync('\uFEFF$csv\r\n');
    });
  }
}
