import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_theme.dart';
import '../../core/campus_place.dart';
import '../../core/place_badge.dart';
import '../map/campus_map.dart';
import 'location_details_page.dart';

class PlaceTile extends StatelessWidget {
  const PlaceTile({
    super.key,
    required this.place,
    required this.map,
    this.distance,
    this.origin,
    this.originAt,
    this.onPick,
  });

  final CampusPlace place;
  final CampusMap map;
  final String? distance;
  final LatLng? origin;
  final DateTime? originAt;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      place.id,
      place.category.label,
      ?distance,
      if (place.approximate) place.source.label,
      if (place.collegeAccess) 'Restricted access',
    ].join('  ·  ');
    return ListTile(
      tileColor: Colors.white,
      minLeadingWidth: 0,
      horizontalTitleGap: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppTheme.border),
      ),
      onTap:
          onPick ??
          () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              settings: const RouteSettings(name: '/location-details'),
              builder: (detailsContext) => LocationDetailsPage(
                place: place,
                location: map.location,
                origin: origin,
                originAt: originAt,
                onView: () => map.open(detailsContext, place),
                onDirections: (walk) =>
                    map.directions(detailsContext, place, walk: walk),
              ),
            ),
          ),
      leading: PlaceBadge(place.category, icon: place.icon),
      title: Text(
        place.name,
        style: const TextStyle(
          color: AppTheme.ink,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTheme.supporting.copyWith(fontSize: 12),
      ),
      trailing: const Icon(
        LucideIcons.chevronRight,
        size: 17,
        color: AppTheme.muted,
      ),
    );
  }
}
