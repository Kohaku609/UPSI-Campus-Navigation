import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_theme.dart';
import '../../core/campus_sheet.dart';
import '../locations/place_tile.dart';
import '../map/campus_map.dart';
import '../search/search_sheet.dart';
import 'location_service.dart';

void showNearbySheet(
  BuildContext context,
  LocationService location,
  CampusMap map,
) {
  showCampusSheet(
    context,
    title: 'Nearby Facilities',
    child: _NearbyPanel(location: location, map: map),
  );
}

class _NearbyPanel extends StatefulWidget {
  const _NearbyPanel({required this.location, required this.map});

  final LocationService location;
  final CampusMap map;

  @override
  State<_NearbyPanel> createState() => _NearbyPanelState();
}

class _NearbyPanelState extends State<_NearbyPanel> {
  List<NearbyPlace>? _results;
  LatLng? _origin;
  DateTime? _originAt;
  LocationProblem? _problem;
  bool _settingsFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final fix = await widget.location.current();
      final position = fix.coordinates;
      if (!mounted) return;
      setState(() {
        _originAt = fix.time ?? DateTime.now();
        _origin = LatLng(position.latitude, position.longitude);
        _results = nearestFacilities(position, campus: widget.map.campus);
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _problem = error is LocationProblem
            ? error
            : LocationProblem.unavailable;
      });
    }
  }

  void _retry() {
    setState(() {
      _settingsFailed = false;
      _problem = null;
      _results = null;
    });
    _load();
  }

  Future<void> _settings(LocationProblem problem) async {
    try {
      if (await widget.location.settings(problem)) return;
    } on Exception {
      // Sesetengah peranti tidak menyokong pautan terus ke tetapan.
    }
    if (!mounted) return;
    setState(() => _settingsFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    final problem = _problem;
    if (results == null && problem == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Finding your location…', style: AppTheme.supporting),
          ],
        ),
      );
    }
    if (problem != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(problem.message, style: AppTheme.supporting),
          if (_settingsFailed)
            const Text('Open Settings manually from your Android home screen.'),
          const SizedBox(height: 18),
          if (problem == LocationProblem.disabled ||
              problem == LocationProblem.approximate ||
              problem == LocationProblem.blocked)
            FilledButton(
              onPressed: () => _settings(problem),
              child: const Text('Open settings'),
            ),
          TextButton(onPressed: _retry, child: const Text('Try again')),
          TextButton(
            onPressed: () => showSearchSheet(context, widget.map, focus: false),
            child: const Text('Browse without location'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          '${widget.map.campus.code} facilities by straight-line distance from your location.',
          style: AppTheme.supporting,
        ),
        for (final result in results!)
          PlaceTile(
            place: result.place,
            origin: _origin,
            originAt: _originAt,
            map: widget.map,
            distance: distanceLabel(result.metres),
          ),
        TextButton.icon(
          onPressed: _retry,
          icon: const Icon(LucideIcons.refreshCw, size: 17),
          label: const Text('Refresh location'),
        ),
      ],
    );
  }
}
