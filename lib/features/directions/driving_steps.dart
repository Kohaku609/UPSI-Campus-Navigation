part of 'campus_route.dart';

/// Flags from build_drive_network.py. Count roads leaving a roundabout
/// instead of announcing every bend as a turn.
List<RouteStep> _drivingSteps(CampusRoute route) {
  const circle = 1, exit = 2, junction = 4, link = 8;
  final flags = route.driveFlags!;
  final names = route.names, path = route.path, offsets = route.offsets;
  final steps = <RouteStep>[];
  void add(int i, RouteAction action, String text) {
    steps.add(RouteStep(action, text, path[i], offsets[i]));
  }

  if (offsets.first > 8) {
    steps.add(
      RouteStep(
        RouteAction.join,
        'Start from the marked road',
        route.origin,
        0,
      ),
    );
  }
  if (flags.first & circle == 0) {
    final road = names.first.isEmpty ? '' : ' on ${names.first}';
    add(
      0,
      RouteAction.straight,
      'Head ${_compass(travelBearing(path[0], path[1]))}$road',
    );
  }
  for (var i = 0; i < flags.length; i++) {
    if (flags[i] & circle != 0) {
      final start = i;
      var exits = 0;
      while (i < flags.length && flags[i] & circle != 0) {
        if (flags[i] & exit != 0) exits++;
        i++;
      }
      final name = names[start].isEmpty ? 'Roundabout' : names[start];
      final onto = i == names.length || names[i].isEmpty
          ? ''
          : ' onto ${names[i]}';
      final instruction = i == names.length || exits == 0
          ? 'follow the route'
          : 'take exit $exits$onto';
      add(start, RouteAction.roundabout, '$name · $instruction');
      continue;
    }
    if (i == 0 || offsets.last - offsets[i] < 5) continue;
    final nextRoad = names[i].isNotEmpty && names[i] != names[i - 1];
    final onRamp = flags[i] & link != 0 && flags[i - 1] & link == 0;
    final choice = flags[i - 1] & junction != 0;
    if (!choice && !nextRoad && !onRamp) continue;
    var before = i - 1, after = i + 1;
    while (before > 0 && offsets[i] - offsets[before] < 12) {
      before--;
    }
    while (after < path.length - 1 && offsets[after] - offsets[i] < 12) {
      after++;
    }
    final delta =
        (travelBearing(path[i], path[after]) -
                travelBearing(path[before], path[i]) +
                540) %
            360 -
        180;
    final turn = delta.abs() >= 35;
    final road = names[i].isEmpty ? '' : ' onto ${names[i]}';
    if (onRamp) {
      add(
        i,
        delta.abs() < 12
            ? RouteAction.straight
            : delta > 0
            ? RouteAction.right
            : RouteAction.left,
        'Take the ramp$road',
      );
    } else if (turn) {
      add(
        i,
        delta > 0 ? RouteAction.right : RouteAction.left,
        'Turn ${delta > 0 ? "right" : "left"}$road',
      );
    } else if (nextRoad) {
      add(i, RouteAction.straight, 'Continue on ${names[i]}');
    } else if (choice &&
        delta.abs() >= 16 &&
        offsets[i] - steps.last.offset > 15) {
      add(
        i,
        delta > 0 ? RouteAction.right : RouteAction.left,
        'Keep ${delta > 0 ? "right" : "left"}',
      );
    }
  }
  steps.add(
    RouteStep(
      RouteAction.arrive,
      'Road access near destination',
      path.last,
      route.length,
    ),
  );
  return steps;
}
