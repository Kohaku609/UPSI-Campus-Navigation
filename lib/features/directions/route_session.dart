import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import 'route_network.dart';
import 'route_simulation.dart';
import 'campus_route.dart';
import 'travel_mode.dart';

/// Named starts support manual steps or a simulation. Only GPS follows the device.
class RouteSession {
  RouteSession(
    RouteNetwork localNetwork,
    LatLng origin,
    LatLng destination, {
    this.startName,
    this.originAt,
    this.requestedMode = TravelMode.automatic,
  }) : network = localNetwork,
       route = localNetwork.route(origin, destination);

  RouteSession.online(
    this.route,
    DrivingLookup lookup, {
    this.startName,
    this.originAt,
    this.requestedMode = TravelMode.automatic,
  }) : network = null,
       _lookup = lookup;

  RouteSession._copy(RouteSession other)
    : route = other.route,
      network = other.network,
      _lookup = other._lookup,
      originAt = other.originAt,
      requestedMode = other.requestedMode,
      startName = other.startName;

  RouteSession fresh() => RouteSession._copy(this);

  final RouteNetwork? network;
  DrivingLookup? _lookup;
  bool offRoute = false;
  bool recalculating = false;
  DateTime? _retryAfter;
  int _detour = 0;

  /// One in-flight lookup. Keep the last usable route through a signal loss.
  Future<bool> refresh(LatLng point) async {
    if (!offRoute ||
        recalculating ||
        _lookup == null ||
        finished ||
        (_retryAfter?.isAfter(DateTime.now()) ?? false)) {
      return false;
    }
    recalculating = true;
    final detour = _detour;
    try {
      final replacement = await _lookup!(point, route.destination);
      if (finished || !offRoute || detour != _detour) return false;
      route = replacement;
      offRoute = false;
      index = 0;
      progress = 0;
      return true;
    } on RouteProblem {
      if (finished || !offRoute || detour != _detour) return false;
      rethrow;
    } finally {
      recalculating = false;
      _retryAfter = DateTime.now().add(const Duration(seconds: 12));
    }
  }

  final String? startName;
  // Preserve the measurement time through network requests and previews.
  final DateTime? originAt;
  final TravelMode requestedMode;
  TravelMode get mode => route.modeAt(progress);
  CampusRoute route;
  bool started = false;
  bool follow = true;
  int index = 0;
  double progress = 0;
  bool get driving => route.drivingAt(progress);
  bool get live => startName == null;
  RouteSimulation? simulation;
  bool get manual => !live && simulation == null;
  bool get finished => index == route.steps.length - 1;
  double get remaining => math.max(0, route.length - progress);
  RouteStep get instruction => route.steps[index];
  RouteStep? get next => finished ? null : route.steps[index + 1];
  LatLng? get previewPoint =>
      manual && started && !finished ? instruction.start : null;

  void begin() {
    started = true;
    follow = true;
  }

  void beginSimulation() {
    if (!manual || started) return;
    simulation = RouteSimulation(route);
    begin();
  }

  void advanceSimulation() {
    final demo = simulation;
    if (demo == null || demo.paused || finished) return;
    demo.advance();
    if (demo.finished) {
      _arrive();
    } else {
      _progressTo(demo.distance);
    }
  }

  void previewStep(int step) {
    if (!manual || step < 0 || step >= route.steps.length) return;
    started = true;
    index = step;
    progress = instruction.offset;
  }

  /// Project onto the route to update progress. Recalculate from the new
  /// position when it has left the route corridor, including the end links.
  bool update(LatLng fix) {
    if (!live || !started || finished) return false;
    final toPin = metres(fix, route.destination);
    final toArrival = route.endsOnFoot
        ? toPin
        : math.min(toPin, metres(fix, route.path.last));
    if (toArrival <= 15) {
      _arrive();
      return false;
    }
    final points = route.bounds;
    var gap = double.infinity;
    var along = 0.0;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      // Skip distant road segments before allocating a projection on long trips.
      if (route.online &&
          (fix.latitude < math.min(a.latitude, b.latitude) - 0.001 ||
              fix.latitude > math.max(a.latitude, b.latitude) + 0.001 ||
              fix.longitude < math.min(a.longitude, b.longitude) - 0.001 ||
              fix.longitude > math.max(a.longitude, b.longitude) + 0.001)) {
        continue;
      }
      final projection = projectOnSegment(fix, a, b);
      final distance = metres(fix, projection);
      if (distance < gap) {
        gap = distance;
        final offset = i == 1 ? 0.0 : route.offsets[i - 2];
        final part = metres(a, projection);
        if (route.online && i > 1 && i <= route.path.length) {
          final segment = metres(a, b);
          final length = route.offsets[i - 1] - offset;
          along = offset + (segment == 0 ? 0 : part / segment * length);
        } else {
          along = offset + part;
        }
      }
    }
    if (gap > (driving ? 45 : 30) || progress - along > (driving ? 70 : 35)) {
      if (!offRoute) _detour++;
      offRoute = true;
      if (_lookup != null) return false;
      // A single fix outside the graph must not discard the active trip.
      // Retry on each following fix and resume if we rejoin the old path.
      try {
        route = network!.route(fix, route.destination);
      } on RouteProblem catch (problem) {
        if (problem == RouteProblem.outside ||
            problem == RouteProblem.disconnected ||
            problem == RouteProblem.samePin) {
          return false;
        }
        rethrow;
      }
      offRoute = false;
      progress = 0;
      index = 0;
      return true;
    }
    // A fix beside the final link can project onto the pin while still
    // outside the arrival radius. Do not show zero until arrival.
    offRoute = false;
    final limit = math.max(0.0, route.length - toArrival);
    _progressTo(math.min(limit, math.max(progress, along)));
    return false;
  }

  void _progressTo(double value) {
    progress = value;
    while (index < route.steps.length - 2 && next!.offset <= progress + 5) {
      index++;
    }
  }

  void _arrive() {
    offRoute = false;
    index = route.steps.length - 1;
    progress = route.length;
  }
}
