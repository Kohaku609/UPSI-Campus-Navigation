import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_theme.dart';
import '../../core/campus_place.dart';
import '../../core/campus_sheet.dart';
import '../../data/campus_locations.dart';
import '../../core/campus.dart';
import '../home/widgets/campus_selector.dart';
import '../locations/place_tile.dart';
import '../map/campus_map.dart';

Future<CampusPlace?> showSearchSheet(
  BuildContext context,
  CampusMap map, {
  Category? category,
  bool focus = true,
  bool pickOnMap = false,
  String title = 'Search Destination',
}) {
  return showCampusSheet<CampusPlace>(
    context,
    title: title,
    expanded: true,
    child: _SearchPanel(
      map: map,
      initialCategory: category,
      focus: focus,
      pickOnMap: pickOnMap,
    ),
  );
}

class _SearchPanel extends StatefulWidget {
  const _SearchPanel({
    required this.map,
    required this.initialCategory,
    required this.focus,
    required this.pickOnMap,
  });

  final CampusMap map;
  final Category? initialCategory;
  final bool focus;
  final bool pickOnMap;

  @override
  State<_SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<_SearchPanel> {
  final _query = TextEditingController();
  late Campus campus = widget.map.campus;
  late Category? _category = widget.initialCategory;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final places = locationsFor(campus);
    final matches = CampusPlace.matcher(_query.text);
    final results = places
        .where(
          (place) =>
              (_category == null || place.category == _category) &&
              matches(place),
        )
        .toList();
    // Precise codes such as KA, KAB and B1 precede substring matches.
    final code = _query.text.trim().toUpperCase();
    final exact = results.indexWhere((p) => p.id == code);
    if (exact > 0) results.insert(0, results.removeAt(exact));
    // Letak kategori yang dipilih dari Home di sebelah "All".
    final filters = <Category?>{
      null,
      ?widget.initialCategory,
      ...Category.values.where((c) => places.any((p) => p.category == c)),
    };

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (widget.initialCategory == null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            sliver: SliverToBoxAdapter(
              child: CampusSelector(
                selected: campus,
                showTitle: false,
                onSelect: (value) {
                  if (value == campus) return;
                  setState(() {
                    campus = value;
                    _category = null;
                  });
                },
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: TextField(
              controller: _query,
              autofocus: widget.focus,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              decoration: InputDecoration(
                hintText: 'Enter location name',
                prefixIcon: const Icon(LucideIcons.search, size: 19),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () => setState(_query.clear),
                      ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            child: Row(
              spacing: 8,
              children: [
                for (final category in filters)
                  ChoiceChip(
                    selected: category == _category,
                    showCheckmark: false,
                    shape: const StadiumBorder(),
                    side: BorderSide(
                      color: category == _category
                          ? AppTheme.blue
                          : AppTheme.border,
                    ),
                    selectedColor: AppTheme.blue,
                    label: Text(category?.label ?? 'All'),
                    labelStyle: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                      color: category == _category
                          ? Colors.white
                          : AppTheme.ink,
                    ),
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          sliver: SliverToBoxAdapter(
            child: Text(
              '${results.length} ${results.length == 1 ? "location" : "locations"}  ·  ${campus.title}',
              style: AppTheme.supporting.copyWith(fontSize: 12),
            ),
          ),
        ),
        if (results.isEmpty)
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 18),
                const Text('No matching locations', style: AppTheme.heading),
                TextButton(
                  onPressed: () => setState(() {
                    _category = null;
                    _query.clear();
                  }),
                  child: const Text('Show all locations'),
                ),
              ],
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverList.separated(
              itemCount: results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) => PlaceTile(
                place: results[index],
                map: widget.map,
                onPick: widget.pickOnMap
                    ? () => Navigator.pop(context, results[index])
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
