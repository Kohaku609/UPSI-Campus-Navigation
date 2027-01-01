import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_map/flutter_map.dart' show Epsg3857, LatLngBounds;
import 'package:latlong2/latlong.dart';

import '../../core/campus.dart';
import '../../core/campus_place.dart';
import '../../data/campus_locations.dart';
import '../directions/campus_route.dart';

/// Extent of the local inter-campus map (tool/campus_bounds.py).
final upsiArea = LatLngBounds(
  const LatLng(3.6765, 101.502),
  const LatLng(3.737, 101.548),
);

final _walkingAreas = {
  Campus.ksajs: LatLngBounds(
    const LatLng(3.6765, 101.5165),
    const LatLng(3.695, 101.535),
  ),
  Campus.ksas: LatLngBounds(
    const LatLng(3.710, 101.512),
    const LatLng(3.737, 101.548),
  ),
};

LatLngBounds campusBounds(Campus campus) => _walkingAreas[campus]!;

/// Use the same campus extracts for GPS pan, offline features and routing.
Campus? campusAt(LatLng point) {
  for (final entry in _walkingAreas.entries) {
    if (entry.value.contains(point)) return entry.key;
  }
  return null;
}

extension PlacePosition on CampusPlace {
  LatLng get point => LatLng(latitude, longitude);
}

Color routeLineColor(CampusRoute route, String id) =>
    route.mixed && id.startsWith('walk')
    ? const Color(0xFF007A59)
    : const Color(0xFF155DEC);

typedef CampusPins = Map<LatLng, List<CampusPlace>>;

final _pins = {
  for (final campus in Campus.values) campus: groupPlaces(locationsFor(campus)),
};

CampusPins pinsFor(Campus campus) => _pins[campus]!;

/// Reserve room for all tappable pins before placing any short codes.
/// Work in map pixels so a pan doesn't change which labels are shown.
Set<LatLng> spacedPinLabels(
  CampusPins groups,
  double zoom,
  CampusPlace? selected,
) {
  final anchors = {
    for (final point in groups.keys)
      point: const Epsg3857().latLngToOffset(point, zoom - 0.125),
  };
  final occupied = [
    for (final p in anchors.values) Rect.fromLTWH(p.dx - 23, p.dy - 48, 46, 48),
  ];
  final labels = <LatLng>{};
  for (final entry in anchors.entries) {
    final places = groups[entry.key]!;
    if (entry.key != selected?.point &&
        (places.length != 1 || places.single.approximate)) {
      continue;
    }
    final p = entry.value;
    final box = Rect.fromLTWH(p.dx - 43, p.dy - 71, 86, 21);
    if (occupied.any(box.overlaps)) continue;
    labels.add(entry.key);
    occupied.add(box);
  }
  return labels;
}

CampusPins groupPlaces(Iterable<CampusPlace> places) {
  final groups = <LatLng, List<CampusPlace>>{};
  for (final place in places) {
    groups.putIfAbsent(place.point, () => []).add(place);
  }
  return groups;
}

/// Group nearby markers at overview zoom. Never move a selected building
/// to a cluster centroid. Zooming in separates neighbouring buildings.
CampusPins visiblePins(Campus campus, double zoom, CampusPlace? selected) {
  final pins = pinsFor(campus);
  final radius = 44 * 156200 / math.pow(2, zoom);
  final groups = <LatLng, List<CampusPlace>>{};
  if (selected != null) groups[selected.point] = [...pins[selected.point]!];
  for (final entry in pins.entries) {
    if (entry.key == selected?.point) continue;
    var anchor = entry.key;
    var nearest = radius;
    for (final p in groups.keys) {
      final gap = metres(p, entry.key);
      if (gap < nearest) {
        nearest = gap;
        anchor = p;
      }
    }
    groups.putIfAbsent(anchor, () => []).addAll(entry.value);
  }
  return groups;
}
