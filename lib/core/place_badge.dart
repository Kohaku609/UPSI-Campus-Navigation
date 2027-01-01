import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'campus_place.dart';

/// Use the same category colours from the directory through to the map.
Color categoryColor(Category category) => switch (category) {
  Category.cafeteria || Category.library => const Color(0xFFB35812),
  Category.faculty => AppTheme.green,
  Category.surau || Category.lectureHall => const Color(0xFF7447B0),
  Category.office => const Color(0xFFB43F5A),
  _ => AppTheme.blue,
};

class PlaceBadge extends StatelessWidget {
  const PlaceBadge(this.category, {super.key, this.icon, this.size = 42});
  final Category category;
  final IconData? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(category);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.095),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(icon ?? category.icon, size: size * 0.5, color: color),
    );
  }
}
