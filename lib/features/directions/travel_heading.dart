import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import 'campus_route.dart';

/// Course over ground, in degrees clockwise from north. A stationary
/// phone has no new course, even when the user turns the handset.
class TravelHeading {
  LatLng? _anchor;
  double? degrees;

  void reset([LatLng? point]) {
    _anchor = point;
    degrees = null;
  }

  void add(LatLng point, {double? course, double accuracy = 0}) {
    final previous = _anchor;
    if (previous == null || metres(previous, point) > 2000) {
      reset(point);
      return;
    }

    // Accumulate small walking steps until the change exceeds the noise.
    final threshold = course == null ? math.max(5.0, accuracy * 0.8) : 2.0;
    if (metres(previous, point) < threshold) return;
    final bearing = (course ?? travelBearing(previous, point)) % 360;
    _anchor = point;
    if (degrees == null || angleChange(degrees!, bearing).abs() >= 5) {
      degrees = bearing;
    }
  }
}

/// Shortest turn, including the transition across north.
double angleChange(double from, double to) => (to - from + 540) % 360 - 180;
