import 'dart:convert';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../core/campus.dart';
import 'map_points.dart';

/// Both campus maps, the connecting road and Satellite share one OSM extract.
/// Only the displayed features are filtered. Routing uses its own networks.
class CampusGeometry {
  CampusGeometry._(Map<String, dynamic> json)
    : _features = {
        for (final entry in (json['layers'] as Map<String, dynamic>).entries)
          entry.key: [
            for (final line in entry.value as List)
              [
                for (final point in line as List)
                  LatLng(
                    (point[0] as num).toDouble(),
                    (point[1] as num).toDouble(),
                  ),
              ],
          ],
      },
      mainRoads = (json['mainRoads'] as List).cast<int>().toSet();

  final Map<String, List<List<LatLng>>> _features;
  final Set<int> mainRoads;

  Iterable<List<LatLng>> features(String kind, [Campus? campus]) {
    final all = _features[kind]!;
    if (campus == null) return all;
    final bounds = campusBounds(campus);
    return all.where((points) => points.any(bounds.contains));
  }

  static Future<CampusGeometry>? _source;

  static Future<CampusGeometry> load() => _source ??= _read();

  static Future<CampusGeometry> _read() async {
    try {
      final json = await rootBundle.loadString(
        'assets/data/intercampus_basemap.json',
      );
      final map = CampusGeometry._(jsonDecode(json) as Map<String, dynamic>);
      _source = SynchronousFuture(map);
      return map;
    } catch (_) {
      _source = null;
      rethrow;
    }
  }
}
