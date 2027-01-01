import '../core/campus.dart';
import '../core/campus_place.dart';
import 'ksajs_locations.dart';
import 'ksas_locations.dart';

Map<Campus, List<CampusPlace>>? _catalog;

/// Install one validated snapshot before the app's map and search widgets mount.
void installCampusCatalog(Map<Campus, List<CampusPlace>> catalog) {
  _catalog = Map.unmodifiable({
    for (final campus in Campus.values)
      campus: List.unmodifiable(catalog[campus]!),
  });
}

List<CampusPlace> locationsFor(Campus campus) =>
    _catalog?[campus] ??
    switch (campus) {
      Campus.ksajs => ksajsLocations,
      Campus.ksas => ksasLocations,
    };
