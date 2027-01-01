import '../core/campus_place.dart';

/// UPSI identifies these blocks but publishes a single map reference
/// per complex. Move a block to ksas_locations.dart when surveyed.
Iterable<CampusPlace> complexBlocks(List<CampusPlace> directory) sync* {
  const codes = {
    'KA': 'ABCD',
    'KAB': 'ABCDE',
    'KZ': 'ABCDE',
    'KAHS': 'ABCDEF',
    'KHAR': '123456',
    'KUO': '123456',
  };
  for (final entry in codes.entries) {
    final site = directory.singleWhere((p) => p.id == entry.key);
    for (final code in entry.value.split('')) {
      if (directory.any((p) => p.id == '${site.id}-$code')) continue;
      final international = site.id == 'KAB' && code == 'A';
      yield CampusPlace(
        id: '${site.id}-$code',
        campus: site.campus,
        name:
            '${site.id} · Blok $code${international ? " · Kolej Antarabangsa" : ""}',
        category: site.category == Category.college
            ? Category.college
            : Category.block,
        latitude: site.latitude,
        longitude: site.longitude,
        source: PinSource.complex,
        aliases:
            '${site.name} ${site.id}$code ${international ? "international" : ""}',
        description:
            'This pin marks ${site.name}. Check signs for Blok $code. '
            'The individual entrance has not been verified.',
      );
    }
  }
}
