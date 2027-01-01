import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app_theme.dart';
import '../../../core/campus.dart';
import '../../../core/campus_place.dart';
import '../../../core/place_badge.dart';
import '../../../data/campus_locations.dart';

class PopularLocations extends StatelessWidget {
  const PopularLocations({
    super.key,
    required this.campus,
    required this.onSeeAll,
    required this.onCategory,
  });
  final Campus campus;
  final VoidCallback onSeeAll;
  final ValueChanged<Category> onCategory;

  @override
  Widget build(BuildContext context) {
    final categories = [
      Category.faculty,
      campus == Campus.ksas ? Category.block : Category.library,
      Category.cafeteria,
      Category.surau,
      campus == Campus.ksas ? Category.college : Category.block,
      Category.office,
    ];
    final counts = <Category, int>{};
    for (final place in locationsFor(campus)) {
      counts.update(place.category, (n) => n + 1, ifAbsent: () => 1);
    }
    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Popular locations', style: AppTheme.heading),
            ),
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.only(left: 8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'See all',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(width: 4),
                  Icon(LucideIcons.arrowRight, size: 16),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        LayoutBuilder(
          builder: (context, box) {
            final wide =
                box.maxWidth >=
                300 * MediaQuery.textScalerOf(context).scale(13) / 13;
            final columns = wide ? 2 : 1;
            return Column(
              spacing: 10,
              children: [
                for (int row = 0; row < categories.length; row += columns)
                  IntrinsicHeight(
                    child: Row(
                      spacing: 10,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final category
                            in categories.skip(row).take(columns))
                          Expanded(
                            child: _CategoryTile(
                              category,
                              counts[category] ?? 0,
                              () => onCategory(category),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile(this.category, this.count, this.onTap);
  final Category category;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    elevation: 1.5,
    shadowColor: const Color(0x211A4365),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: const BorderSide(color: AppTheme.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
        child: Row(
          children: [
            PlaceBadge(category, size: 38),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.label,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  Text(
                    count == 1 ? '1 place' : '$count places',
                    style: AppTheme.supporting.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
