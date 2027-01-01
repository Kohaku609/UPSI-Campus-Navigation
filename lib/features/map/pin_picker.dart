import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/campus_place.dart';
import '../../core/campus_sheet.dart';
import 'map_points.dart';

/// Shared by the on-device and Google maps.
Future<CampusPlace?> pickPin(
  BuildContext context,
  List<CampusPlace> places,
) async {
  if (places.length == 1) return places.single;
  return showCampusSheet<CampusPlace>(
    context,
    title: places.every((p) => p.point == places.first.point)
        ? 'Places at this pin'
        : 'Places in this area',
    child: Column(
      children: [
        for (final place in places)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(place.icon, color: AppTheme.green),
            title: Text(place.name),
            subtitle: Text(place.pinLabel),
            onTap: () => Navigator.pop(context, place),
          ),
      ],
    ),
  );
}
