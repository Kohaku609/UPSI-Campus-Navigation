import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import 'travel_mode.dart';

part 'driving_steps.dart';

// Local planar approximation for short distances around both campuses (3.7° N).
const _north = 111195.0;
const _east = 110965.0;

double metres(LatLng a, LatLng b) {
  final x = (b.longitude - a.longitude) * _east;
  final y = (b.latitude - a.latitude) * _north;
  return math.sqrt(x * x + y * y);
}

LatLng projectOnSegment(LatLng p, LatLng a, LatLng b) {
  final dx = (b.longitude - a.longitude) * _east;
  final dy = (b.latitude - a.latitude) * _north;
  final square = dx * dx + dy * dy;
  if (square == 0) return a;
  final dot =
      (p.longitude - a.longitude) * _east * dx +
      (p.latitude - a.latitude) * _north * dy;
  final fraction = (dot / square).clamp(0.0, 1.0);
  return LatLng(
    a.latitude + fraction * (b.latitude - a.latitude),
    a.longitude + fraction * (b.longitude - a.longitude),
  );
}

double travelBearing(LatLng a, LatLng b) =>
    math.atan2(
      (b.longitude - a.longitude) * _east,
      (b.latitude - a.latitude) * _north,
    ) *
    180 /
    math.pi;

String _compass(double bearing) => const [
  'north',
  'north-east',
  'east',
  'south-east',
  'south',
  'south-west',
  'west',
  'north-west',
][((bearing + 22.5) % 360 / 45).floor()];

enum RouteAction { join, straight, left, right, roundabout, entrance, arrive }

class RouteStep {
  const RouteStep(this.action, this.text, this.start, this.offset);
  final RouteAction action;
  final String text;
  final LatLng start;
  final double offset;
}

/// Only the solid segment follows mapped roads. The two dotted links
/// estimate the gaps between the pins and the road network.
class CampusRoute {
  CampusRoute(
    this.origin,
    this.destination,
    this.path,
    this.names, {
    this.driveFlags,
    this.driveSeconds,
    TravelMode? mode,
    double? roadDistance,
    List<({RouteAction action, String text, int at})>? turns,
  }) : _legs = null,
       mode =
           mode ??
           (driveFlags != null || driveSeconds != null
               ? TravelMode.car
               : TravelMode.walking) {
    assert(names.length == path.length - 1);
    assert(driveFlags == null || driveFlags!.length == names.length);
    offsets = [metres(origin, path.first)];
    for (var i = 1; i < path.length; i++) {
      offsets.add(offsets.last + metres(path[i - 1], path[i]));
    }
    final measured = offsets.last - offsets.first;
    if (roadDistance != null && measured > 0) {
      for (var i = 1; i < offsets.length; i++) {
        offsets[i] =
            offsets.first +
            (offsets[i] - offsets.first) * roadDistance / measured;
      }
    }
    steps = turns == null
        ? (driving ? _drivingSteps(this) : _instructions())
        : [
            if (offsets.first > 10)
              RouteStep(
                RouteAction.join,
                'Reach the highlighted road',
                origin,
                0,
              ),
            for (final turn in turns)
              RouteStep(
                turn.action,
                turn.text,
                path[turn.at],
                offsets[turn.at],
              ),
            RouteStep(
              RouteAction.arrive,
              'Destination access road',
              path.last,
              offsets.last,
            ),
          ];
  }

  // Retain each leg's own road geometry and distance scale. The connecting
  // point is the college gate, even when a provider snaps to a road nearby.
  CampusRoute.transfer(CampusRoute first, CampusRoute second)
    : assert(first.destination == second.origin),
      assert(!first.mixed && !second.mixed),
      _legs = (first, second),
      mode = first.mode == TravelMode.walking ? second.mode : first.mode,
      origin = first.origin,
      destination = second.destination,
      driveFlags = null,
      driveSeconds = first.driveSeconds ?? second.driveSeconds,
      path = [...first.path, first.destination, ...second.path],
      names = [...first.names, '', '', ...second.names] {
    offsets = [
      ...first.offsets,
      first.length,
      for (final distance in second.offsets) first.length + distance,
    ];
    final change = second.mode == TravelMode.walking
        ? 'KAB / KZ gate · Continue on foot if authorised'
        : 'KAB / KZ gate · Continue by vehicle outside the gate';
    final next = second.steps.first;
    final instruction =
        next.offset <= 0.1 && next.action == RouteAction.straight
        ? '$change. ${next.text}.'
        : change;
    steps = [
      ...first.steps.take(first.steps.length - 1),
      RouteStep(RouteAction.join, instruction, first.destination, first.length),
      for (final step in second.steps)
        if (step.offset > 0.1 || step.action == RouteAction.arrive)
          RouteStep(
            step.action,
            step.text,
            step.start,
            first.length + step.offset,
          ),
    ];
  }

  final (CampusRoute, CampusRoute)? _legs;
  bool get mixed => _legs != null;
  final TravelMode mode;
  bool get endsOnFoot => (_legs?.$2.mode ?? mode) == TravelMode.walking;
  TravelMode modeAt(double progress) {
    if (_legs case (final first, final second)) {
      return progress < first.length ? first.mode : second.mode;
    }
    return mode;
  }

  bool drivingAt(double progress) => modeAt(progress).vehicle;

  String get modeLabel {
    if (_legs case (final first, final second)) {
      if (first.mode != second.mode) {
        return '${first.mode.action} + ${second.mode.action.toLowerCase()}';
      }
    }
    return mode.action;
  }

  final LatLng origin;
  final LatLng destination;
  final List<LatLng> path;
  final List<String> names;
  // Per-segment flags for driving. Walking paths have no vehicle transitions.
  final List<int>? driveFlags;
  final double? driveSeconds;
  bool get online => driveSeconds != null;
  bool get driving => mode.vehicle;
  // Offline estimate, including the short dotted access links. No live traffic.
  int minutes(double distance) {
    if (_legs case (final first, final second)) {
      return first.minutes(math.max(0.0, distance - second.length)) +
          second.minutes(math.min(distance, second.length));
    }
    if (online && mode != TravelMode.motorcycle) {
      return (driveSeconds! / 60 * distance / length).ceil();
    }
    return switch (mode) {
      TravelMode.motorcycle => (distance / 420).ceil(),
      TravelMode.car => (distance / 500).ceil(),
      TravelMode.bicycle => (distance / 200).ceil(),
      _ => walkMinutes(distance),
    };
  }

  String durationLabel(double distance) {
    final n = minutes(distance);
    if (n < 60) return '$n min';
    return '${n ~/ 60} h ${n % 60} min';
  }

  late final List<double> offsets;
  late final List<RouteStep> steps;
  late final double length = switch (_legs) {
    (final first, final second) => first.length + second.length,
    null => offsets.last + metres(path.last, destination),
  };
  late final List<LatLng> bounds = List.unmodifiable([
    origin,
    ...path,
    destination,
  ]);
  Iterable<({String id, List<LatLng> points, bool dotted})> get lines sync* {
    if (_legs case (final first, final second)) {
      for (final leg in [first, second]) {
        for (final line in leg.lines) {
          final id = first.mode == second.mode
              ? '${identical(leg, first) ? "first" : "second"}-${line.id}'
              : line.dotted
              ? '${leg.driving ? "drive" : "walk"}-${line.id}'
              : line.id;
          yield (id: id, points: line.points, dotted: line.dotted);
        }
      }
      return;
    }
    if (path.length > 1) {
      yield (id: driving ? 'drive' : 'walk', points: path, dotted: false);
    }
    if (offsets.first > 1) {
      yield (id: 'entry', points: [origin, path.first], dotted: true);
    }
    if (metres(path.last, destination) > 1) {
      yield (id: 'exit', points: [path.last, destination], dotted: true);
    }
  }

  List<RouteStep> _instructions() {
    final result = <RouteStep>[];
    if (offsets.first > 8) {
      final road = names.isEmpty || names.first.isEmpty
          ? 'the highlighted route'
          : names.first;
      result.add(
        RouteStep(
          RouteAction.join,
          'Use a marked exit to reach $road',
          origin,
          0,
        ),
      );
    }
    if (path.length > 1) {
      final heading = _compass(travelBearing(path[0], path[1]));
      final road = names.first.isEmpty ? '' : ' on ${names.first}';
      result.add(
        RouteStep(
          RouteAction.straight,
          'Head $heading$road',
          path.first,
          offsets.first,
        ),
      );
    }
    for (var i = 1; i < path.length - 1; i++) {
      if (names[i] == 'KAB / KZ' && names[i - 1] != names[i]) {
        result.add(
          RouteStep(
            RouteAction.join,
            'KAB / KZ gate · Enter on foot only if authorised',
            path[i],
            offsets[i],
          ),
        );
        continue;
      }
      // Span short curve segments so a bend is not announced as many turns.
      var before = i - 1;
      var after = i + 1;
      while (before > 0 && offsets[i] - offsets[before] < 8) {
        before--;
      }
      while (after < path.length - 1 && offsets[after] - offsets[i] < 8) {
        after++;
      }
      final angle =
          (travelBearing(path[i], path[after]) -
                  travelBearing(path[before], path[i]) +
                  540) %
              360 -
          180;
      if (angle.abs() < 40 ||
          offsets[i] - result.last.offset < 10 ||
          offsets.last - offsets[i] < 5) {
        continue;
      }
      final right = angle > 0;
      final road = names[i].isEmpty ? '' : ' onto ${names[i]}';
      result.add(
        RouteStep(
          right ? RouteAction.right : RouteAction.left,
          'Turn ${right ? "right" : "left"}$road',
          path[i],
          offsets[i],
        ),
      );
    }
    if (metres(path.last, destination) > 8 || result.isEmpty) {
      result.add(
        RouteStep(
          RouteAction.entrance,
          'Follow entrance signs to the pin',
          path.last,
          offsets.last,
        ),
      );
    }
    result.add(
      RouteStep(RouteAction.arrive, 'Destination pin', destination, length),
    );
    return result;
  }
}

int walkMinutes(double distance) => (distance / 75).ceil();
