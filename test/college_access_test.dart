import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/core/campus_place.dart';
import 'package:upsi_campus_navigation/data/campus_locations.dart';
import 'package:upsi_campus_navigation/features/directions/campus_route.dart';
import 'package:upsi_campus_navigation/features/directions/route_network.dart';
import 'package:upsi_campus_navigation/features/directions/route_planner.dart';
import 'package:upsi_campus_navigation/features/directions/walk_network.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final places = locationsFor(Campus.ksas);
  CampusPlace place(String id) => places.singleWhere((p) => p.id == id);
  final bus = place('BUS-KAB');
  final old = locationsFor(Campus.ksajs).singleWhere((p) => p.id == 'FKMT');
  late WalkNetwork walks;
  setUpAll(() async {
    walks = await WalkNetwork.forCampus(Campus.ksas);
  });

  test('Only college destinations snap inside the controlled area', () {
    for (final p in places) {
      expect(walks.insideCollege(p.point), p.collegeAccess, reason: p.id);
    }
    expect(walks.insideCollege(walks.collegeGate), isFalse);
    expect(bus.collegeAccess, isFalse);
    final public = walks.route(place('B8').point, bus.point);
    expect(public.names, isNot(contains('KAB / KZ')));
    expect(public.destination, bus.point);
    final pins = [
      'KAB',
      'KZ',
      'KAB-B',
      'KAB-D',
      'KAB-E',
      'KZ-C',
      'FALAH',
      'KAFE-KZ',
      'CU-KZ',
    ];
    expect(pins.map((id) => place(id).point).toSet(), hasLength(pins.length));
    for (final id in ['KAB-A', 'KAB-C', 'KZ-A', 'KZ-B', 'KZ-D', 'KZ-E']) {
      expect(place(id).source, PinSource.complex);
      expect(place(id).point, place(id.split('-').first).point);
    }
  });

  test(
    'Walk from the bus stop via the gate and finish on the selected pin',
    () async {
      for (final p in places.where((p) => p.collegeAccess)) {
        final session = await routeTo(destination: p, origin: bus.point);
        final r = session.route;
        expect(r.driving, isFalse);
        expect(r.origin, bus.point);
        expect(r.destination, p.point);
        expect(r.path, contains(walks.collegeGate));
        expect(r.names.last, 'KAB / KZ');
        expect(r.steps.last.start, p.point);
        expect(metres(r.path.last, p.point), lessThan(65), reason: p.id);
        session.begin();
        for (final fix in [bus.point, walks.collegeGate]) {
          session.update(fix);
          expect(session.finished, isFalse);
        }
        session.update(p.point);
        expect(session.finished, isTrue);
        final reverse = walks.route(p.point, bus.point);
        expect(reverse.path, contains(walks.collegeGate));
      }
    },
  );

  test(
    'Inter-campus navigation changes mode at the gate in both directions',
    () async {
      final pin = place('KZ-C');
      for (final inbound in [true, false]) {
        final start = inbound ? old : pin;
        final end = inbound ? pin : old;
        final session = await routeTo(
          destination: end,
          origin: start.point,
          start: start,
        );
        final r = session.route;
        expect(r.mixed, isTrue);
        expect(session.startName, start.name);
        expect(r.destination, end.point);
        expect(r.endsOnFoot, inbound);
        expect(session.driving, inbound);
        expect(
          r.steps.where((s) => s.action == RouteAction.arrive),
          hasLength(1),
        );
        expect(
          r.steps.map((s) => s.offset),
          orderedEquals(r.steps.map((s) => s.offset).toList()..sort()),
        );
        expect(r.lines.map((line) => line.id).toSet().length, r.lines.length);
        final motor = r.lines.singleWhere((l) => l.id == 'drive');
        final foot = r.lines.singleWhere((l) => l.id == 'walk');
        expect(motor.points.any(walks.insideCollege), isFalse);
        expect(foot.points, contains(walks.collegeGate));
        session.beginSimulation();
        for (var i = 0; i < 3000 && !session.finished; i++) {
          session.advanceSimulation();
        }
        expect(session.finished, isTrue);
        expect(session.driving, !inbound);
        expect(
          session.simulation!.point,
          inbound ? end.point : motor.points.last,
        );
      }
    },
  );

  test(
    'Online drive requests the gate, then GPS follows the offline walk',
    () async {
      final pin = place('KZ-C');
      const origin = LatLng(6.1264, 102.2386);
      var calls = 0;
      final session = await routeTo(
        destination: pin,
        origin: origin,
        lookup: (from, to) async {
          calls++;
          expect(to, walks.collegeGate);
          return CampusRoute(
            from,
            to,
            [from, to],
            ['Road'],
            driveSeconds: 22000,
            roadDistance: 400000,
            turns: [(action: RouteAction.straight, text: 'Drive', at: 0)],
          );
        },
      );
      final route = session.route;
      expect(
        route.length,
        closeTo(
          400000 + walks.route(walks.collegeGate, pin.point).length,
          0.01,
        ),
      );
      session.begin();
      session.update(walks.collegeGate);
      expect(session.finished, isFalse);
      expect(session.driving, isFalse);
      expect(session.instruction.text, contains('on foot'));
      session.update(route.path.last);
      expect(session.finished, isFalse);
      expect(session.remaining, greaterThan(15));
      session.update(pin.point);
      expect(session.finished, isTrue);

      final reroute = session.fresh()..begin();
      reroute.update(place('KAB-D').point);
      expect(await reroute.refresh(place('KAB-D').point), isTrue);
      expect(reroute.route.driving, isFalse);
      expect(reroute.route.destination, pin.point);
      expect(calls, 1);
    },
  );

  test('Refuse a provider response that stops far from the gate', () async {
    await expectLater(
      routeTo(
        destination: place('KAB'),
        origin: const LatLng(6, 102),
        lookup: (from, to) async => CampusRoute(
          from,
          to,
          [from, bus.point],
          ['Road'],
          driveSeconds: 3600,
          turns: [],
        ),
      ),
      throwsA(RouteProblem.noRoad),
    );
  });
}
