import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_theme.dart';
import '../../core/campus_place.dart';
import '../../core/campus.dart';
import '../../core/place_badge.dart';

class MapPlaceCard extends StatelessWidget {
  const MapPlaceCard({
    super.key,
    required this.campus,
    required this.place,
    required this.showUser,
    this.emulator = false,
    this.accuracy,
    this.weakSignal = false,
    this.outside = false,
    required this.distance,
    required this.onPressed,
    required this.onDirections,
  });

  final Campus campus;
  final CampusPlace? place;
  final bool showUser;
  final bool emulator;
  final double? accuracy;
  final bool weakSignal;
  final bool outside;
  final String? distance;
  final VoidCallback onPressed;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    final title =
        place?.name ??
        (showUser
            ? (weakSignal
                  ? 'GPS signal lost'
                  : emulator
                  ? 'Simulated location'
                  : 'You are here')
            : campus.title);
    final label = place == null
        ? (showUser
              ? (emulator ? 'EMULATOR GPS' : 'CURRENT LOCATION')
              : 'UPSI  ·  ${campus.code}')
        : place!.pinLabel.toUpperCase();
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (place case final destination?)
                      PlaceBadge(
                        destination.category,
                        icon: destination.icon,
                        size: 48,
                      )
                    else
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.ice,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          showUser
                              ? LucideIcons.navigation
                              : LucideIcons.school,
                          color: AppTheme.blue,
                          size: 23,
                        ),
                      ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.green,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.heading,
                          ),
                          if (showUser && (weakSignal || (accuracy ?? 0) > 0))
                            Text(
                              weakSignal
                                  ? 'Waiting for accurate GPS'
                                  : 'Estimated accuracy ±${accuracy!.ceil()} m',
                              style: AppTheme.supporting.copyWith(fontSize: 12),
                            ),
                          if (showUser && !weakSignal && outside)
                            Text(
                              emulator
                                  ? 'Outside UPSI. Set the emulator GPS in Extended controls → Location.'
                                  : 'Choose a destination for online driving directions.',
                              style: AppTheme.supporting.copyWith(fontSize: 12),
                            ),
                          if (distance != null)
                            Text(
                              '$distance · straight-line distance',
                              style: AppTheme.supporting.copyWith(fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (place == null)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppTheme.blue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          child: Text(
                            'Places',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                    else
                      const Icon(
                        LucideIcons.chevronUp,
                        color: AppTheme.blue,
                        size: 21,
                      ),
                  ],
                ),
                if (place != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onDirections,
                      icon: const Icon(Icons.directions_rounded),
                      label: const Text('Directions'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
