import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Index candidate roads once when loading a local graph. The search still
/// projects onto each candidate and applies the exact 80 m limit in metres().
class SegmentIndex {
  // At UPSI 0.001 degree is over 110 m in either axis. Padding on all sides
  // includes junctions, cell boundaries and the interior of long segments.
  static const _cellsPerDegree = 500;
  static const _padding = 0.001;
  final _cells = <(int, int), List<int>>{};
  int _count = 0;
  bool _fullScan = false;

  static int _cell(double value) => (value * _cellsPerDegree).floor();

  void add(LatLng a, LatLng b) {
    final id = _count++;
    if (_fullScan) return;
    final left = _cell(math.min(a.longitude, b.longitude) - _padding);
    final right = _cell(math.max(a.longitude, b.longitude) + _padding);
    final top = _cell(math.max(a.latitude, b.latitude) + _padding);
    final bottom = _cell(math.min(a.latitude, b.latitude) - _padding);
    // Avoid constructing an enormous rectangle for non-campus test graphs.
    if ((right - left + 1) * (top - bottom + 1) > 4096) {
      _fullScan = true;
      _cells.clear();
      return;
    }
    for (var x = left; x <= right; x++) {
      for (var y = bottom; y <= top; y++) {
        (_cells[(x, y)] ??= []).add(id);
      }
    }
  }

  // Insertion order preserves the original tie-break at intersections.
  Iterable<int> near(LatLng p) {
    if (!p.longitude.isFinite || !p.latitude.isFinite) return const [];
    if (_fullScan) return Iterable<int>.generate(_count);
    return _cells[(_cell(p.longitude), _cell(p.latitude))] ?? const [];
  }
}
