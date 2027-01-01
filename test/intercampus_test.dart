import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/data/campus_locations.dart';
import 'package:upsi_campus_navigation/features/directions/campus_route.dart';
import 'package:upsi_campus_navigation/features/directions/drive_network.dart';
import 'package:upsi_campus_navigation/features/directions/college_access.dart';
import 'package:upsi_campus_navigation/features/directions/walk_network.dart';
import 'package:upsi_campus_navigation/features/directions/route_network.dart';
import 'package:upsi_campus_navigation/features/directions/route_planner.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';
import 'package:upsi_campus_navigation/features/map/local_campus_layer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final old = locationsFor(Campus.ksajs);
  final newer = locationsFor(Campus.ksas);
  final fkmt = old.singleWhere((p) => p.id == 'FKMT');
  final b8 = newer.singleWhere((p) => p.id == 'B8');

  test('One-way road and prohibited turn cannot be traversed in reverse', () {
    final graph = DriveNetwork.fromJson(
      jsonEncode({
        'nodes': [
          [3.0, 101.0],
          [3.0, 101.001],
          [3.001, 101.001],
          [3.001, 101.0],
        ],
        'names': ['ring', 'shortcut'],
        'baseCount': 5,
        'states': [
          [0, 1, 0, 0, 1],
          [1, 2, 0, 0, 2],
          [2, 3, 0, 0, 3],
          [3, 0, 0, 0, 0],
          [1, 3, 1, 0, 3],
        ],
      }),
    );
    const a = LatLng(3, 101.0002), b = LatLng(3, 101.0008);
    expect(graph.route(a, b).length, closeTo(67, 1));
    final reverse = graph.route(b, a);
    expect(reverse.length, greaterThan(360));
    expect(reverse.names, isNot(contains('shortcut')));
    expect(reverse.path, contains(const LatLng(3.001, 101.001)));
    expect(
      () => graph.route(a, const LatLng(4, 102)),
      throwsA(RouteProblem.outside),
    );
  });

  test('GPS, named start and mid-route fixes select the right network', () async {
    final walk = await routeTo(
      origin: old.firstWhere((p) => p.id == 'PTB').point,
      destination: fkmt,
    );
    expect(walk.route.driving, isFalse);
    expect(walk.route.length.round(), 316);
    final gps = await routeTo(origin: b8.point, destination: fkmt);
    final preview = await routeTo(
      origin: fkmt.point,
      destination: b8,
      start: fkmt,
    );
    expect(gps.live, isTrue);
    expect(preview.live, isFalse);
    for (final s in [gps, preview]) {
      final r = s.route;
      expect(r.driving, isTrue);
      expect(
        r.names,
        containsAll([
          'Lebuhraya Proton City',
          'Lebuhraya Behrang-Tanjung Malim',
        ]),
      );
      expect(
        r.steps.map((step) => step.action),
        contains(RouteAction.roundabout),
      );
      expect(r.length, inInclusiveRange(5200, 11000));
      expect(r.minutes(r.length), lessThan(walkMinutes(r.length)));
      expect(r.steps.last.action, RouteAction.arrive);
      expect(r.lines.first.id, 'drive');
      debugPrint(
        '${s.live ? "B8 to FKMT" : "FKMT to B8"} ${r.length.round()} m, ${r.minutes(r.length)} min',
      );
    }
    expect(gps.route.path, isNot(orderedEquals(preview.route.path.reversed)));
    final mid = gps.route.path.firstWhere(
      (p) => p.latitude < 3.706 && p.latitude > 3.698,
    );
    final drive = await routeTo(origin: mid, destination: fkmt);
    expect(drive.route.driving, isTrue);
    expect(drive.route.length, lessThan(gps.route.length));
    gps.begin();
    gps.update(mid);
    expect(gps.progress, greaterThan(1000));
    gps.update(fkmt.point);
    expect(gps.finished, isTrue);
    expect(gps.remaining, 0);
    final map = await CampusShapes.load(Campus.ksas, intercampus: true);
    expect(
      map.roads.any(
        (road) =>
            road.points.any((p) => p.latitude > 3.698 && p.latitude < 3.706),
      ),
      isTrue,
    );
  });

  test(
    'Every distinct start connects to all pins on the other campus in both directions',
    () {
      final graph = CollegeAccess(
        DriveNetwork.fromJson(
          File('assets/data/intercampus_drive.json').readAsStringSync(),
        ),
        WalkNetwork.fromJson(
          File('assets/data/ksas_walk.json').readAsStringSync(),
        ),
      );
      var total = 0;
      final a = old.map((p) => p.point).toSet(),
          b = newer.map((p) => p.point).toSet();
      for (final origin in a) {
        for (final destination in b) {
          for (final r in [
            graph.route(origin, destination),
            graph.route(destination, origin),
          ]) {
            expect(
              r.length,
              inInclusiveRange(metres(origin, destination) - 0.1, 18000),
            );
            expect(r.path.length, greaterThan(20));
            expect(r.names, hasLength(r.path.length - 1));
            expect(r.steps.last.offset, r.length);
            // A gate approached from outside can use a different road.
            expect(
              r.path.any((p) => p.latitude > 3.695 && p.latitude < 3.710),
              isTrue,
            );
            expect(
              r.steps.every((s) => s.offset >= 0 && s.offset <= r.length),
              isTrue,
            );
            total++;
          }
        }
      }
      expect(total, 2 * a.length * b.length);
      debugPrint('Inter-campus routes checked: $total');
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
