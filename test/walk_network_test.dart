import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:upsi_campus_navigation/features/directions/route_network.dart';
import 'package:upsi_campus_navigation/features/directions/walk_network.dart';
import 'package:upsi_campus_navigation/features/directions/campus_route.dart';
import 'package:upsi_campus_navigation/features/directions/route_session.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';
import 'package:upsi_campus_navigation/data/ksajs_locations.dart';
import 'package:upsi_campus_navigation/data/campus_locations.dart';
import 'package:upsi_campus_navigation/core/campus.dart';

void main() {
  final network = WalkNetwork.fromJson(
    File('assets/data/ksajs_walk.json').readAsStringSync(),
  );
  LatLng pin(String id) => ksajsLocations.firstWhere((p) => p.id == id).point;

  for (final campus in Campus.values) {
    test(
      'All ${campus.code} walking endpoints are connected',
      () {
        final network = WalkNetwork.fromJson(
          File('assets/data/${campus.name}_walk.json').readAsStringSync(),
        );
        final stops = locationsFor(campus).map((p) => p.point).toSet();
        var pairs = 0;
        for (final a in stops) {
          for (final b in stops) {
            if (a == b) continue;
            if (metres(a, b) <= 15) {
              expect(() => network.route(a, b), throwsA(RouteProblem.samePin));
              pairs++;
              continue;
            }
            final route = network.route(a, b);
            expect(route.length, greaterThanOrEqualTo(metres(a, b) - 0.01));
            expect(
              route.length,
              lessThan(campus == Campus.ksajs ? 2000 : 6000),
            );
            expect(route.path, isNotEmpty);
            expect(route.names, hasLength(route.path.length - 1));
            expect(route.steps.last.action, RouteAction.arrive);
            expect(route.steps.last.offset, route.length);
            if (route.path.length > 1) {
              expect(
                route.lines.where((l) => !l.dotted).single.points,
                route.path,
              );
            }
            expect(route.length, closeTo(network.route(b, a).length, 0.5));
            pairs++;
          }
        }
        expect(pairs, stops.length * (stops.length - 1));
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }

  test(
    'Direction and distance use the connected road shape and partial segments',
    () {
      final roads = WalkNetwork.fromJson(
        '{"nodes":[[3,101],[3,101.001],[3.001,101.001],[3.001,101]],"edges":[[0,1,"A"],[1,2,"B"],[2,3,"C"]]}',
      );
      final route = roads.route(
        const LatLng(3, 101.0005),
        const LatLng(3.001, 101.0005),
      );
      expect(route.length, closeTo(222, 1));
      expect(
        route.steps.map((s) => s.text),
        containsAll(['Head east on A', 'Turn left onto B', 'Turn left onto C']),
      );
      final reverse = roads.route(route.destination, route.origin);
      expect(reverse.steps.map((s) => s.action), contains(RouteAction.right));
      expect(walkMinutes(route.length), 3);
      expect(
        roads
            .route(const LatLng(3, 101.0001), const LatLng(3, 101.0006))
            .length,
        closeTo(55.5, 0.5),
      );
    },
  );

  test(
    'Same or distant origins and disconnected segments give an explanation',
    () {
      expect(
        () => network.route(pin('PTB'), pin('TCER')),
        throwsA(RouteProblem.samePin),
      );
      expect(
        () => network.route(const LatLng(37, -122), pin('FKMT')),
        throwsA(RouteProblem.outside),
      );
      final roads = WalkNetwork.fromJson(
        '{"nodes":[[3,101],[3,101.001],[3.001,101.001],[3.001,101]],"edges":[[0,1,"A"],[2,3,"C"]]}',
      );
      expect(
        () => roads.route(const LatLng(3, 101), const LatLng(3.001, 101)),
        throwsA(RouteProblem.disconnected),
      );
    },
  );

  test(
    'Live guidance advances, recalculates after a detour and detects arrival',
    () {
      final session = RouteSession(network, pin('PTB'), pin('FKMT'));
      final initial = session.remaining;
      session.begin();
      expect(session.update(session.route.path.first), isFalse);
      expect(session.index, greaterThan(0));
      expect(session.remaining, lessThan(initial));
      expect(session.update(pin('AN-NUR')), isTrue);
      expect(session.route.origin, pin('AN-NUR'));
      expect(session.route.destination, pin('FKMT'));
      expect(session.finished, isFalse);
      session.update(pin('FKMT'));
      expect(session.remaining, 0);
      expect(session.finished, isTrue);
    },
  );

  test(
    'A GPS detour outside the local graph preserves the trip until recovery',
    () {
      final nav = RouteSession(network, pin('PTB'), pin('FKMT'))..begin();
      final previous = nav.route;
      expect(nav.update(const LatLng(3.692, 101.540)), isFalse);
      expect(nav.route, same(previous));
      expect(nav.offRoute, isTrue);
      expect(nav.finished, isFalse);
      nav.update(pin('AN-NUR'));
      expect(nav.offRoute, isFalse);
      expect(nav.route.origin, pin('AN-NUR'));
      nav.update(pin('FKMT'));
      expect(nav.finished, isTrue);
    },
  );

  test('Campus preview is independent of GPS fixes', () {
    final preview = RouteSession(
      network,
      pin('PTB'),
      pin('FKMT'),
      startName: 'Library',
    );
    preview.begin();
    preview.update(pin('FKMT'));
    expect(preview.index, 0);
    preview.previewStep(1);
    expect(preview.progress, preview.route.steps[1].offset);
    preview.previewStep(preview.route.steps.length - 1);
    expect(preview.finished, isTrue);
  });
}
