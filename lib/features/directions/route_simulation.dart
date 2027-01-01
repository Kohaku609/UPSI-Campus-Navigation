import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import 'campus_route.dart';
import 'travel_mode.dart';

/// Accelerated rehearsal on the selected route. Kept entirely separate from
/// Android location so a demo can never become the user's actual position.
class RouteSimulation {
  RouteSimulation(CampusRoute route)
    : _points = [
        route.origin,
        ...route.path,
        if (route.endsOnFoot) route.destination,
      ],
      _offsets = [0, ...route.offsets, if (route.endsOnFoot) route.length],
      _route = route {
    _skipDuplicates();
  }

  final List<LatLng> _points;
  final List<double> _offsets;
  final CampusRoute _route;
  double get _stride => (switch (_route.modeAt(distance)) {
    TravelMode.bicycle => 14.0,
    TravelMode.motorcycle => 28.0,
    TravelMode.car => 32.0,
    _ => 5.0,
  }).clamp(0.0, _route.length / 12);
  int _segment = 0;
  double distance = 0;
  bool paused = false;
  bool get finished => distance >= _offsets.last;
  double get bearing =>
      travelBearing(_points[_segment], _points[_segment + 1]) % 360;

  LatLng get point {
    if (finished) return _points.last;
    final a = _points[_segment], b = _points[_segment + 1];
    final t =
        (distance - _offsets[_segment]) /
        (_offsets[_segment + 1] - _offsets[_segment]);
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
  }

  void _skipDuplicates() {
    while (_segment < _points.length - 2 &&
        _offsets[_segment + 1] <= distance) {
      _segment++;
    }
  }

  void advance() {
    if (finished || paused) return;
    distance = math.min(distance + _stride, _offsets.last);
    _skipDuplicates();
  }
}
