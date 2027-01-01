import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/campus.dart';
import '../../data/peninsula_outlines.dart';
import '../directions/campus_route.dart';
import 'campus_geometry.dart';
import 'map_points.dart';

/// Context for the journey overview before street tiles arrive. This layer
/// is independent of the online road geometry, and never supplies a route.
class PeninsulaOverview extends StatelessWidget {
  const PeninsulaOverview({super.key});

  static final _background = IgnorePointer(
    child: ColoredBox(
      color: const Color(0xFFE3EFF8),
      child: PolygonLayer(
        polygons: [
          for (final ring in peninsulaOutlines)
            Polygon(
              points: [for (final (lon, lat) in ring) LatLng(lat, lon)],
              color: const Color(0xFFE0F1DE),
              borderColor: const Color(0xFF84AD9F),
              borderStrokeWidth: 1.4,
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      MapCamera.of(context).zoom <= 11 ? _background : const SizedBox.shrink();
}

/// A small vector map bundled with the APK. The shapes are independent of
/// the routable graph, so a road's presence does not imply walking access.
class CampusShapes {
  CampusShapes._(CampusGeometry geometry, Campus? campus) {
    Iterable<List<LatLng>> shapes(String kind) =>
        geometry.features(kind, campus);
    for (final (kind, color) in [
      ('green', const Color(0xFFAADDC9)),
      ('water', const Color(0xFFABE0F7)),
      ('building', const Color(0xFFCADBDF)),
    ]) {
      for (final points in shapes(kind)) {
        areas.add(
          Polygon(
            points: points,
            color: color,
            borderStrokeWidth: 0.7,
            borderColor: const Color(0x290F5F70),
          ),
        );
      }
    }
    final streets = shapes('street');
    roads.addAll([
      for (final line in shapes('river'))
        Polyline(points: line, color: const Color(0xFF94D4EF), strokeWidth: 6),
      for (final line in streets)
        Polyline(
          points: line,
          color: const Color(0xFFB7D4CB),
          strokeWidth: 6.6,
        ),
      for (final line in streets)
        Polyline(points: line, color: Colors.white, strokeWidth: 5.0),
      for (final line in shapes('path'))
        Polyline(
          points: line,
          color: const Color(0xFFFDF9EB),
          strokeWidth: 2.5,
        ),
    ]);
  }
  final areas = <Polygon>[];
  final roads = <Polyline>[];
  // Reuse identical geometry widgets across GPS updates. The layers
  // themselves subscribe to the map camera for culling and panning.
  late final Widget drawing = IgnorePointer(
    child: Stack(
      fit: StackFit.expand,
      children: [
        PolygonLayer(polygons: areas),
        PolylineLayer(polylines: roads),
      ],
    ),
  );
  static final _loaded = <Campus?, CampusShapes>{};
  static Future<CampusShapes> load(Campus campus, {bool intercampus = false}) {
    final key = intercampus ? null : campus;
    // A cached geometry returns synchronously, including on the first
    // switch from the satellite overlay to an offline campus map.
    return CampusGeometry.load().then(
      (geometry) =>
          _loaded.putIfAbsent(key, () => CampusShapes._(geometry, key)),
    );
  }
}

class LocalCampusLayer extends StatelessWidget {
  const LocalCampusLayer({
    super.key,
    required this.campus,
    this.intercampus = false,
  });
  final bool intercampus;
  final Campus campus;
  @override
  Widget build(BuildContext context) => FutureBuilder<CampusShapes>(
    key: ValueKey((campus, intercampus)),
    future: CampusShapes.load(campus, intercampus: intercampus),
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (snapshot.hasError) {
        return const Center(child: Text('Campus map data unavailable'));
      }
      if (data == null) return const SizedBox.shrink();
      return data.drawing;
    },
  );
}

/// Shared by the interactive map and the small route preview on Location details.
class RouteLineLayer extends StatelessWidget {
  const RouteLineLayer({super.key, required this.route, this.compact = false});
  final CampusRoute route;
  final bool compact;

  @override
  Widget build(BuildContext context) => PolylineLayer(
    polylines: [
      for (final line in route.lines)
        Polyline(
          points: line.points,
          color: routeLineColor(route, line.id),
          strokeWidth: compact
              ? 3.5
              : line.dotted
              ? 5
              : 6,
          borderColor: Colors.white,
          borderStrokeWidth: compact ? 1.3 : 2,
          pattern: line.dotted
              ? const StrokePattern.dotted(spacingFactor: 2)
              : const StrokePattern.solid(),
        ),
    ],
  );
}
