import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/app_theme.dart';
import '../../core/meta_footer.dart';
import '../../core/campus_place.dart';
import '../../core/place_badge.dart';

import '../directions/direction_sheets.dart';
import '../directions/route_network.dart';
import '../directions/route_planner.dart';

import '../directions/route_session.dart';
import '../directions/travel_mode.dart';
import '../map/map_points.dart';

import '../nearby/location_service.dart';
import 'location_preview.dart';

/// Rajah 3.4. A shared destination view for search, Nearby and map pins.
class LocationDetailsPage extends StatefulWidget {
  const LocationDetailsPage({
    super.key,
    required this.place,
    required this.location,
    required this.onView,
    required this.onDirections,
    this.origin,
    this.originAt,
    this.fromMap = false,
  });
  final CampusPlace place;
  final LocationService location;
  final VoidCallback onView;
  final ValueChanged<RouteSession?> onDirections;
  final LatLng? origin;
  final DateTime? originAt;
  final bool fromMap;

  @override
  State<LocationDetailsPage> createState() => _LocationDetailsPageState();
}

class _LocationDetailsPageState extends State<LocationDetailsPage> {
  RouteSession? _estimate;
  RouteProblem? _issue;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Only an explicit My location action may submit GPS to a route server.
    final origin = widget.origin;
    if (origin != null &&
        upsiArea.contains(origin) &&
        !LocationFix.expired(widget.originAt, DateTime.now())) {
      _fromFix(origin);
    }
  }

  Future<void> _fromFix(LatLng origin) async {
    _busy = true;
    try {
      final route = await routeTo(
        destination: widget.place,
        origin: origin,
        originAt: widget.originAt,
        lookup: (_, _) async => throw RouteProblem.outside,
      );
      if (mounted) _estimate = route;
    } on RouteProblem catch (problem) {
      _issue = problem;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseStart() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final walk = await planRoute(
        context,
        widget.place,
        widget.location,
        initialMode: _estimate?.requestedMode ?? TravelMode.automatic,
      );
      if (mounted && walk != null) {
        _estimate = walk;
        _issue = null;
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _directions() {
    final walk = _estimate;
    // A later return to this screen must not reopen a completed journey.
    final stale =
        walk != null &&
        walk.live &&
        LocationFix.expired(walk.originAt, DateTime.now());
    widget.onDirections(stale ? null : walk?.fresh());
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final walk = _estimate;
    final metresLeft = walk?.route.length;
    final driving = walk?.route.driving ?? false;
    final buttonLabel = widget.fromMap
        ? 'Center on pin'
        : place.source == PinSource.landmark
        ? 'View landmark on map'
        : 'View on map';
    return Scaffold(
      bottomNavigationBar: const SafeArea(
        top: false,
        child: MetaFooter(compact: true),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Location details', style: AppTheme.heading),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PlaceBadge(place.category, icon: place.icon, size: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              place.name,
                              style: AppTheme.heading.copyWith(
                                fontSize: 20,
                                height: 1.28,
                              ),
                            ),
                            const SizedBox(height: 9),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: categoryColor(
                                  place.category,
                                ).withValues(alpha: 0.09),
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                child: Text(
                                  place.approximate
                                      ? '${place.category.label} · ${place.source.label}'
                                      : place.category.label,
                                  style: TextStyle(
                                    color: categoryColor(place.category),
                                    fontWeight: FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (place.collegeAccess)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        place.accessNotice,
                        style: AppTheme.supporting,
                      ),
                    ),
                  if (metresLeft != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _Metric(
                            icon: Icons.pin_drop_outlined,
                            value: distanceLabel(metresLeft),
                            caption: walk!.route.mixed
                                ? walk.route.modeLabel
                                : walk.route.mode == TravelMode.bicycle
                                ? 'Cycling distance'
                                : walk.route.mode == TravelMode.motorcycle
                                ? 'Motorcycle distance'
                                : driving
                                ? 'Driving distance'
                                : 'Walking distance',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Metric(
                            icon: Icons.schedule_rounded,
                            value: walk.route.durationLabel(metresLeft),
                            caption: walk.route.mixed
                                ? 'Estimated time'
                                : walk.route.mode == TravelMode.bicycle
                                ? 'Estimated cycle'
                                : walk.route.mode == TravelMode.motorcycle
                                ? 'Estimated ride'
                                : driving
                                ? 'Estimated drive'
                                : 'Estimated walk',
                            color: AppTheme.green,
                          ),
                        ),
                      ],
                    ),
                  if (metresLeft != null) const SizedBox(height: 8),
                  Material(
                    color: AppTheme.field,
                    borderRadius: BorderRadius.circular(16),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      leading: const Icon(
                        Icons.trip_origin_rounded,
                        color: AppTheme.blue,
                        size: 20,
                      ),
                      title: Text(
                        walk == null
                            ? 'Choose starting point'
                            : 'From ${walk.startName ?? "my location"}',
                        style: AppTheme.heading.copyWith(fontSize: 14),
                      ),
                      subtitle: walk == null
                          ? Text(switch (_issue) {
                              RouteProblem.samePin =>
                                'You are already near this pin.',
                              RouteProblem.outside =>
                                'Tap My location for online driving directions.',
                              RouteProblem.disconnected =>
                                'No route from this point.',
                              null => 'From your GPS location or a campus stop',
                              final other => other.message,
                            }, style: AppTheme.supporting.copyWith(fontSize: 12))
                          : null,
                      trailing: _busy && ModalRoute.isCurrentOf(context) == true
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              walk == null
                                  ? Icons.chevron_right_rounded
                                  : Icons.edit_outlined,
                              color: AppTheme.blue,
                              size: 19,
                            ),
                      onTap: _busy ? null : _chooseStart,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text('About this location', style: AppTheme.heading),
                  const SizedBox(height: 7),
                  Text(place.description, style: AppTheme.supporting),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, box) {
                      final stacked =
                          box.maxWidth < 340 ||
                          MediaQuery.textScalerOf(context).scale(14) > 16 ||
                          place.approximate;
                      final actions = [
                        FilledButton.icon(
                          onPressed: _busy ? null : _directions,
                          icon: Icon(
                            walk?.route.mode.icon ??
                                Icons.directions_walk_rounded,
                            size: 19,
                          ),
                          label: const Text('Directions'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: widget.onView,
                          icon: const Icon(Icons.map_outlined, size: 18),
                          label: Text(buttonLabel),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            side: const BorderSide(color: Color(0xFFB9D1E7)),
                          ),
                        ),
                      ];
                      if (stacked) {
                        return Column(
                          spacing: 10,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: actions,
                        );
                      }
                      return Row(
                        spacing: 10,
                        children: [
                          for (final action in actions) Expanded(child: action),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  LocationPreview(
                    place: place,
                    route: walk?.route,
                    onOpen: walk == null ? widget.onView : _directions,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    place.campus.title,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(place.campus.address, style: AppTheme.supporting),
                  Text(
                    'Pin source · ${place.source.label}',
                    style: AppTheme.supporting,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.value,
    required this.caption,
    this.color = AppTheme.blue,
  });
  final IconData icon;
  final String value, caption;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.field,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 21, color: color),
        const SizedBox(height: 8),
        Text(value, style: AppTheme.heading.copyWith(fontSize: 19)),
        Text(caption, style: AppTheme.supporting.copyWith(fontSize: 12)),
      ],
    ),
  );
}
