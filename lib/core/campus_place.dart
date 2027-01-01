import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'campus.dart';

enum PinSource {
  directory('UPSI directory'),
  osm('OpenStreetMap'),
  estimate('Estimated pin'),
  landmark('Nearby landmark'),
  complex('Complex pin');

  const PinSource(this.label);
  final String label;
}

enum Category {
  faculty('Faculty', LucideIcons.graduationCap, 'fakulti'),
  library('Library', LucideIcons.library, 'perpustakaan'),
  cafeteria(
    'Cafeteria',
    LucideIcons.utensils,
    'kafe kafeteria cafe food makan',
  ),
  surau('Surau', LucideIcons.mosque, 'solat prayer musolla'),
  office('Office', LucideIcons.building2, 'pejabat pentadbiran'),
  lectureHall('Lecture Hall', LucideIcons.school, 'dewan kuliah'),
  block('Block', Icons.apartment_rounded, 'blok'),
  college('College', Icons.bed_rounded, 'asrama kolej kediaman hostel'),
  facilities('Facilities', LucideIcons.landmark, 'kemudahan');

  const Category(this.label, this.icon, this.keywords);
  final String label;
  final IconData icon;
  final String keywords;
}

/// Medan lokasi mengikut Jadual 3.3. ID juga boleh digunakan untuk carian.
class CampusPlace {
  const CampusPlace({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.description,
    required this.aliases,
    this.campus = Campus.ksajs,
    this.source = PinSource.directory,
  });

  final String id;
  final String name;
  final Category category;
  final double latitude;
  final double longitude;
  final String description;
  final String aliases;
  final Campus campus;
  final PinSource source;

  bool get collegeAccess =>
      id == 'KAB' ||
      id.startsWith('KAB-') ||
      id == 'KZ' ||
      id.startsWith('KZ-') ||
      const {'KAFE-KZ', 'FALAH', 'CU-KZ'}.contains(id);

  String get accessNotice => source == PinSource.complex
      ? 'Authorised access only. This pin marks the college. Check signs for your block.'
      : 'Authorised access only. Follow gate signs and use marked paths to the pin.';

  bool get isCampusPolice => id.startsWith('PB-');
  IconData get icon =>
      isCampusPolice ? Icons.local_police_rounded : category.icon;

  bool get approximate =>
      source == PinSource.estimate ||
      source == PinSource.landmark ||
      source == PinSource.complex;
  String get pinLabel => approximate ? source.label : category.label;

  // Entries are const and shared by the map, search and directions.
  static final _index = Expando<String>();
  String get _searchText => _index[this] ??= _normalize(
    '$id $name $aliases ${category.label} ${category.keywords} ${campus.code}',
  );

  bool matches(String query) => matcher(query)(this);

  static bool Function(CampusPlace) matcher(String query) {
    final normalized = _normalize(query);
    if (normalized.isEmpty) return (_) => true;
    final terms = normalized.split(' ');
    final numbers = terms.where(_number.hasMatch).toList();
    final words = terms.where((t) => !_number.hasMatch(t)).toList();
    final block = _block.firstMatch(normalized)?[0];
    return (place) {
      final index = place._searchText;
      if (block != null && !' $index '.contains(' $block ')) return false;
      if (!words.every(index.contains)) return false;
      return numbers.every((n) => ' $index '.contains(' $n '));
    };
  }

  static final _block = RegExp(r'\bblok ([0-9]+|[a-z])\b');
  static final _number = RegExp(r'^[0-9]+$');
  static final _punctuation = RegExp('[^a-z0-9]+');
  static final _blockSpelling = RegExp(r'\b(?:block|blok) *(\d+|[a-z])\b');

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(_punctuation, ' ')
      .replaceAllMapped(_blockSpelling, (m) => 'blok ${m[1]}')
      .trim();
}
