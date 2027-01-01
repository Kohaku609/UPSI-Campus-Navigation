import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/data/campus_locations.dart';
import 'package:upsi_campus_navigation/data/supabase_catalog.dart';

void main() {
  final sql = File(
    'supabase/migrations/20270102000001_seed_locations.sql',
  ).readAsStringSync();
  final rows = jsonDecode(sql.split(r'$campus_seed$')[1]) as List;

  test(
    'Supabase catalog preserves all existing locations and search metadata',
    () {
      final catalog = SupabaseCatalog.decode(rows);
      for (final campus in Campus.values) {
        final original = locationsFor(campus);
        final actual = catalog[campus]!;
        expect(actual, hasLength(original.length));
        for (var i = 0; i < original.length; i++) {
          final a = actual[i], b = original[i];
          expect(a.id, b.id);
          expect(a.name, b.name);
          expect(a.latitude, b.latitude);
          expect(a.longitude, b.longitude);
          expect(a.category, b.category);
          expect(a.source, b.source);
          expect(a.description, b.description);
          expect(a.aliases, b.aliases);
        }
      }
    },
  );

  test('Incomplete, duplicate or invalid location snapshots are rejected', () {
    expect(() => SupabaseCatalog.decode([]), throwsFormatException);
    expect(
      () => SupabaseCatalog.decode([...rows, rows.first]),
      throwsFormatException,
    );
    final bad = Map<String, dynamic>.from(rows.first);
    bad['latitude'] = 37.422;
    expect(
      () => SupabaseCatalog.decode([bad, ...rows.skip(1)]),
      throwsFormatException,
    );
    expect(
      () => SupabaseCatalog.decode(
        rows.where((row) => row['campus'] == 'ksas').toList(),
      ),
      throwsFormatException,
    );
  });
}
