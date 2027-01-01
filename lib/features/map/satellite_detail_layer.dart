import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'campus_geometry.dart';
import 'map_points.dart';

/// Keep the same georeferenced photo at every zoom. Draw the detail separately
/// so zooming never stretches a rasterised street or building outline.
class SatelliteDetailLayer extends StatelessWidget {
  const SatelliteDetailLayer({super.key});

  static final _cache = Expando<_MapPaths>();

  @override
  Widget build(BuildContext context) => FutureBuilder<CampusGeometry>(
    future: CampusGeometry.load(),
    builder: (context, snapshot) {
      final geometry = snapshot.data;
      if (geometry == null) return const SizedBox.shrink();
      final paths = _cache[geometry] ??= _MapPaths(geometry);
      return IgnorePointer(
        child: MobileLayerTransformer(
          child: CustomPaint(
            painter: _DetailPainter(paths, MapCamera.of(context)),
          ),
        ),
      );
    },
  );
}

enum _Feature { green, water, river, street, main, path, building }

/// Project once at a fixed reference zoom, using local coordinates to avoid
/// losing float precision. Group nearby features and cull by actual path
/// bounds so a long road remains visible even if it starts off screen.
class _MapPaths {
  static const zoom = 17.0;
  static const crs = Epsg3857();
  static final anchor = upsiArea.northWest;
  static final origin = crs.latLngToOffset(anchor, zoom);

  final paths = <_Feature, List<(Rect, Path)>>{};
  _MapPaths(CampusGeometry geometry) {
    Offset project(LatLng point) => crs.latLngToOffset(point, zoom) - origin;
    final bins = <(_Feature, int, int), Path>{};
    for (final kind in _Feature.values) {
      if (kind == _Feature.main) continue;
      for (final (index, points) in geometry.features(kind.name).indexed) {
        if (points.length < 2) continue;
        final type =
            kind == _Feature.street && geometry.mainRoads.contains(index)
            ? _Feature.main
            : kind;
        final first = project(points.first);
        final key = (type, (first.dx / 384).floor(), (first.dy / 384).floor());
        final path = bins.putIfAbsent(key, Path.new);
        path.moveTo(first.dx, first.dy);
        for (final point in points.skip(1)) {
          final next = project(point);
          path.lineTo(next.dx, next.dy);
        }
        if (points.first == points.last) path.close();
      }
    }
    for (final entry in bins.entries) {
      final path = entry.value;
      (paths[entry.key.$1] ??= []).add((path.getBounds(), path));
    }
  }
}

class _DetailPainter extends CustomPainter {
  _DetailPainter(this.paths, MapCamera camera)
    : origin = camera.getOffsetFromOrigin(_MapPaths.anchor),
      scale = camera.getZoomScale(camera.zoom, _MapPaths.zoom),
      zoom = camera.zoom;

  final _MapPaths paths;
  final Offset origin;
  final double scale;
  final double zoom;

  @override
  void paint(Canvas canvas, Size size) {
    final view = Rect.fromPoints(
      -origin / scale,
      (size.bottomRight(Offset.zero) - origin) / scale,
    ).inflate(12 / scale);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void draw(_Feature kind, int color, [double width = 0]) {
      paint
        ..style = width == 0 ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = width / scale
        ..color = Color(color);
      for (final (bounds, path) in paths.paths[kind]!) {
        if (view.overlaps(bounds)) canvas.drawPath(path, paint);
      }
    }

    // Make fine detail progressively more prominent without obscuring pins.
    final detail = (zoom - 15).clamp(0.0, 4.0);
    final street = 0.8 + detail * 1.2;
    final main = street * 1.45;
    draw(_Feature.green, 0x5555A867);
    draw(_Feature.water, 0xC43E93BD);
    draw(_Feature.river, 0xDA6CC1E6, 0.7 + detail * 0.65);
    if (zoom >= 15.5) {
      draw(_Feature.water, 0xCEBCEBFF, 1.0);
      draw(_Feature.building, 0xAD445C71);
      draw(_Feature.building, 0xAA152C40, 1.3 + detail * 0.6);
      draw(_Feature.building, 0xFFF0F7FD, 0.6 + detail * 0.33);
      draw(_Feature.street, 0xB425303B, street + 1.6);
    }
    draw(_Feature.main, 0xB425303B, main + 1.8);
    if (zoom >= 15.5) draw(_Feature.street, 0xF7FFFEF5, street);
    draw(_Feature.main, 0xFFFFD37A, main);
    if (zoom >= 16.75) {
      draw(_Feature.path, 0xD020564E, 3.2);
      draw(_Feature.path, 0xFF83F6CD, 1.6);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DetailPainter old) =>
      paths != old.paths || origin != old.origin || scale != old.scale;
}
