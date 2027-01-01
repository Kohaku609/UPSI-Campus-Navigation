import 'dart:convert';

import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/campus.dart';
import '../core/campus_place.dart';
import '../features/map/map_points.dart';
import 'campus_locations.dart';

/// Load a complete catalog before first use. Invalid or incomplete responses
/// never replace the last valid catalog. The APK includes the original pins.
class SupabaseCatalog {
  static Map<Campus, List<CampusPlace>> decode(List<dynamic> rows) {
    final catalog = {
      for (final campus in Campus.values) campus: <CampusPlace>[],
    };
    final ids = <String>{};
    for (final value in rows) {
      final row = value as Map<String, dynamic>;
      final campus = Campus.values.byName(row['campus'] as String);
      final id = row['id'] as String;
      final name = row['name'] as String;
      final latitude = (row['latitude'] as num).toDouble();
      final longitude = (row['longitude'] as num).toDouble();
      if (id.trim().isEmpty ||
          !ids.add(id) ||
          name.trim().isEmpty ||
          !latitude.isFinite ||
          !longitude.isFinite ||
          !campusBounds(campus).contains(LatLng(latitude, longitude))) {
        throw const FormatException('Invalid campus location');
      }
      catalog[campus]!.add(
        CampusPlace(
          id: id,
          name: name,
          campus: campus,
          category: Category.values.byName(row['category'] as String),
          latitude: latitude,
          longitude: longitude,
          description: row['description'] as String,
          aliases: row['aliases'] as String,
          source: PinSource.values.byName(row['source'] as String),
        ),
      );
    }
    if (catalog.values.any((places) => places.isEmpty)) {
      throw const FormatException('Both campus catalogs must contain data');
    }
    return catalog;
  }

  static Future<void> load(SupabaseClient client, String projectUrl) async {
    final cacheKey = 'campus_catalog_v1:$projectUrl';
    final preferences = SharedPreferencesAsync();
    try {
      final saved = await preferences.getString(cacheKey);
      if (saved != null) {
        installCampusCatalog(decode(jsonDecode(saved) as List));
      }
    } catch (_) {
      // Invalid or unavailable cache: retain the bundled campus directory.
    }

    try {
      final rows = await client
          .from('locations')
          .select(
            'id,campus,name,category,latitude,longitude,description,aliases,source',
          )
          .eq('active', true)
          .order('campus')
          .order('sort_order')
          .order('id')
          .limit(1000)
          .timeout(const Duration(seconds: 4));
      if (rows.length >= 1000) {
        throw const FormatException(
          'Campus catalog exceeds the supported size',
        );
      }
      final catalog = decode(rows);
      installCampusCatalog(catalog);
      try {
        await preferences.setString(cacheKey, jsonEncode(rows));
      } catch (_) {
        // The validated online catalog remains usable for this app session.
      }
    } catch (_) {
      // If the server is offline, the cached or bundled directory remains.
    }
  }
}
