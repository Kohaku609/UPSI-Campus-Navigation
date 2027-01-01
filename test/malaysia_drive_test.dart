import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:upsi_campus_navigation/data/ksas_locations.dart';
import 'package:upsi_campus_navigation/features/directions/campus_route.dart';
import 'package:upsi_campus_navigation/features/directions/malaysia_drive.dart';
import 'package:upsi_campus_navigation/features/directions/route_network.dart';
import 'package:upsi_campus_navigation/features/directions/route_planner.dart';
import 'package:upsi_campus_navigation/features/directions/route_session.dart';
import 'package:upsi_campus_navigation/features/directions/travel_mode.dart';
import 'package:upsi_campus_navigation/features/locations/location_preview.dart';
import 'package:upsi_campus_navigation/features/map/local_campus_layer.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';

const kb = LatLng(6.1264, 102.2386);
const midway = LatLng(5.771964, 102.175968);
final pku = ksasLocations.firstWhere((p) => p.id == 'PKU');

String fixture(LatLng start, {bool border = false}) {
  List<double> xy(LatLng p) => [p.longitude, p.latitude];
  return jsonEncode({
    'code': 'Ok',
    'routes': [
      {
        'distance': 471027.4,
        'duration': 21353.1,
        'legs': [
          {
            'steps': [
              {
                'maneuver': {'type': 'depart'},
                'name': 'Jalan Kota Bharu',
                'geometry': {
                  'coordinates': [
                    xy(start),
                    if (border) ...[
                      [101.5, 6.25],
                      [101.3, 6.20],
                    ],
                    xy(midway),
                  ],
                },
              },
              {
                'maneuver': {'type': 'turn', 'modifier': 'right'},
                'name': 'Jalan Jeli',
                'geometry': {
                  'coordinates': [xy(midway), xy(pku.point)],
                },
              },
              {
                'maneuver': {'type': 'arrive'},
              },
            ],
          },
        ],
      },
    ],
  });
}

void main() {
  test(
    'Selected transport uses the matching OSRM profile and duration',
    () async {
      for (final mode in [
        TravelMode.walking,
        TravelMode.bicycle,
        TravelMode.car,
        TravelMode.motorcycle,
      ]) {
        final service = MalaysiaDrive(
          request: (uri) async {
            expect(uri.path, contains('/routed-${mode.profile}/'));
            return fixture(kb);
          },
        );
        final route = await service.route(kb, pku.point, mode: mode);
        expect(route.mode, mode);
        expect(route.driving, mode.vehicle);
        expect(route.online, isTrue);
        expect(
          route.minutes(route.length),
          mode == TravelMode.motorcycle
              ? (route.length / 420).ceil()
              : (21353.1 / 60).ceil(),
        );
      }
    },
  );

  testWidgets('Long overview shows the peninsula and both ends without tiles', (
    tester,
  ) async {
    final service = MalaysiaDrive(request: (_) async => fixture(kb));
    final route = await tester.runAsync(() => service.route(kb, pku.point));
    expect(route, isNotNull);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocationPreview(place: pku, route: route, onOpen: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PeninsulaOverview), findsOneWidget);
    expect(find.byType(PolygonLayer), findsOneWidget);
    expect(find.byType(TileLayer), findsNothing);
    expect(find.byType(RouteLineLayer), findsOneWidget);
    final markers = tester
        .widget<MarkerLayer>(find.byType(MarkerLayer))
        .markers;
    expect(markers.map((m) => m.point), [kb, pku.point]);
    expect(tester.takeException(), isNull);
  });
  test(
    'GPS in Kelantan uses the route service geometry, duration and turns',
    () async {
      final service = MalaysiaDrive(
        request: (uri) async {
          expect(uri.scheme, 'https');
          expect(uri.path, contains('102.238600,6.126400;'));
          return fixture(kb);
        },
      );
      final session = await routeTo(
        destination: pku,
        origin: kb,
        lookup: service.route,
      );
      final r = session.route;
      expect(r.online, isTrue);
      expect(r.path, [kb, midway, pku.point]);
      expect(r.durationLabel(r.length), '5 h 56 min');
      expect(r.steps[1].action, RouteAction.right);
      session.begin();
      session.update(midway);
      expect(session.index, 1);
      session.update(pku.point);
      expect(session.finished, isTrue);
      expect(session.fresh().started, isFalse);
    },
  );

  test(
    'Non-finite route estimates cannot reach the time or distance labels',
    () async {
      for (final field in ['471027.4', '21353.1']) {
        final broken = MalaysiaDrive(
          request: (_) async => fixture(kb).replaceFirst(field, '1e999'),
        );
        await expectLater(
          broken.route(kb, pku.point),
          throwsA(RouteProblem.noRoad),
        );
      }
    },
  );

  test('Cross-border detour is rejected and retried via Machang', () async {
    var requests = 0;
    final service = MalaysiaDrive(
      request: (uri) async {
        requests++;
        if (requests == 2) expect(uri.path, contains(';102.175968,5.771964;'));
        return fixture(kb, border: requests == 1);
      },
    );
    expect((await service.route(kb, pku.point)).path, [kb, midway, pku.point]);
    expect(requests, 2);
    final rejected = MalaysiaDrive(
      request: (_) async => fixture(kb, border: true),
    );
    await expectLater(
      rejected.route(kb, pku.point),
      throwsA(RouteProblem.border),
    );
  });

  test(
    'Islands across the sea and emulator USA do not send a location',
    () async {
      var calls = 0;
      final service = MalaysiaDrive(
        request: (_) async {
          calls++;
          return '';
        },
      );
      for (final p in [
        const LatLng(5.98, 116.07),
        const LatLng(1.55, 110.34),
        const LatLng(5.28, 115.24),
      ]) {
        await expectLater(
          service.route(p, pku.point),
          throwsA(RouteProblem.overseas),
        );
      }
      await expectLater(
        service.route(const LatLng(37.4, -122.08), pku.point),
        throwsA(RouteProblem.beyondMalaysia),
      );
      expect(calls, 0);
    },
  );

  test(
    'Missing route and positions far from the first road never draw a link',
    () async {
      for (final response in [
        '{"code":"NoRoute"}',
        fixture(const LatLng(5.2, 102.1)),
      ]) {
        final service = MalaysiaDrive(request: (_) async => response);
        await expectLater(
          service.route(kb, pku.point),
          throwsA(RouteProblem.noRoad),
        );
      }
    },
  );

  test(
    'Live reroute has one pending request and ignores a stale response',
    () async {
      final initial = await MalaysiaDrive(
        request: (_) async => fixture(kb),
      ).route(kb, pku.point);
      final pending = Completer<CampusRoute>();
      var calls = 0;
      final nav = RouteSession.online(initial, (a, b) {
        calls++;
        return pending.future;
      })..begin();
      const off = LatLng(6.12, 102.27);
      nav.update(off);
      expect(nav.offRoute, isTrue);
      final change = nav.refresh(off);
      expect(await nav.refresh(off), isFalse);
      nav.update(kb);
      pending.complete(initial);
      expect(await change, isFalse);
      expect(calls, 1);
      expect(nav.recalculating, isFalse);
    },
  );
  test(
    'An earlier reroute cannot overwrite a second unrelated detour',
    () async {
      final initial = await MalaysiaDrive(
        request: (_) async => fixture(kb),
      ).route(kb, pku.point);
      final pending = Completer<CampusRoute>();
      final nav = RouteSession.online(initial, (_, _) => pending.future)
        ..begin();
      const first = LatLng(6.12, 102.27);
      const second = LatLng(6.13, 102.20);
      nav.update(first);
      final change = nav.refresh(first);
      nav.update(kb);
      nav.update(second);
      pending.complete(initial);
      expect(await change, isFalse);
      expect(nav.offRoute, isTrue);
      expect(nav.route, same(initial));
    },
  );

  test(
    'Passing the road endpoint outside the arrival radius does not show zero',
    () {
      const a = LatLng(3.70, 101.52);
      const b = LatLng(3.71, 101.52);
      final road = CampusRoute(
        a,
        b,
        [a, b],
        ['Public road'],
        driveSeconds: 90,
        roadDistance: 1120,
        turns: [(action: RouteAction.straight, text: 'Continue', at: 0)],
      );
      final nav = RouteSession.online(road, (_, _) async => road)..begin();
      nav.update(const LatLng(3.7102, 101.52));
      expect(nav.finished, isFalse);
      expect(nav.remaining, greaterThan(15));
      nav.update(b);
      expect(nav.finished, isTrue);
      expect(nav.remaining, 0);
    },
  );

  test('A successful off-route request resets the driving progress', () async {
    final first = await MalaysiaDrive(
      request: (_) async => fixture(kb),
    ).route(kb, pku.point);
    const off = LatLng(6.12, 102.27);
    final service = MalaysiaDrive(request: (_) async => fixture(off));
    final nav = RouteSession.online(first, service.route)..begin();
    nav.update(off);
    expect(await nav.refresh(off), isTrue);
    expect(nav.route.origin, off);
    expect(nav.offRoute, isFalse);
  });
}
