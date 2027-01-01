import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:latlong2/latlong.dart';

import '../../core/campus_place.dart';
import '../../core/campus.dart';
import '../directions/campus_route.dart';
import 'map_points.dart';
import 'travel_marker.dart';

google.LatLng googlePoint(LatLng point) =>
    google.LatLng(point.latitude, point.longitude);

/// Lapisan Google Maps SDK for Android. Semua ketikan pin dikendalikan
/// oleh skrin kampus, termasuk pertukaran antara Map dan Satellite.
class GoogleCampusLayer extends StatefulWidget {
  const GoogleCampusLayer({
    super.key,
    required this.campus,
    required this.satellite,
    required this.selected,
    required this.initialCenter,
    required this.initialZoom,
    required this.position,
    required this.onCreated,
    required this.onPin,
    required this.onBackgroundTap,
    this.route,
    this.previewPoint,
    this.bearing,
    this.simulated = false,
  });

  final Campus campus;
  final bool satellite;
  final CampusPlace? selected;
  final LatLng initialCenter;
  final double initialZoom;
  final LatLng? position;
  final google.MapCreatedCallback onCreated;
  final ValueChanged<List<CampusPlace>> onPin;
  final VoidCallback onBackgroundTap;
  final CampusRoute? route;
  final LatLng? previewPoint;
  final double? bearing;
  final bool simulated;

  @override
  State<GoogleCampusLayer> createState() => _GoogleCampusLayerState();
}

class _GoogleCampusLayerState extends State<GoogleCampusLayer> {
  late double _zoom = widget.initialZoom;
  double? _movingZoom;
  static final _icons = <bool, Future<google.BitmapDescriptor>>{};
  google.BitmapDescriptor? _arrow;

  @override
  void initState() {
    super.initState();
    _loadArrow();
  }

  @override
  void didUpdateWidget(GoogleCampusLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.simulated != oldWidget.simulated ||
        (widget.bearing != null && oldWidget.bearing == null)) {
      _loadArrow();
    }
  }

  Future<void> _loadArrow() async {
    final demo = widget.simulated;
    _arrow = null;
    if (widget.bearing == null) return;
    final icon = await (_icons[demo] ??= TravelMarker.googleIcon(demo));
    if (mounted && demo == widget.simulated) setState(() => _arrow = icon);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final route = widget.route;
    final campusPins = route == null
        ? visiblePins(widget.campus, _zoom, selected)
        : pinsFor(widget.campus);
    final hasArrow =
        widget.position != null && widget.bearing != null && _arrow != null;
    return google.GoogleMap(
      onCameraMove: (camera) => _movingZoom = camera.zoom,
      onCameraIdle: () {
        if (mounted && _movingZoom != null && _movingZoom != _zoom) {
          setState(() => _zoom = _movingZoom!);
        }
      },
      initialCameraPosition: google.CameraPosition(
        target: googlePoint(widget.initialCenter),
        zoom: widget.initialZoom,
      ),
      onMapCreated: widget.onCreated,
      mapType: widget.satellite ? google.MapType.hybrid : google.MapType.normal,
      mapToolbarEnabled: false,
      myLocationEnabled: false,
      circles: {
        if (widget.position != null && !hasArrow)
          google.Circle(
            circleId: const google.CircleId('verified-fix'),
            center: googlePoint(widget.position!),
            radius: 5,
            strokeWidth: 3,
            strokeColor: Colors.white,
            fillColor: const Color(0xff1559cb),
          ),
      },
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      compassEnabled: false,
      onTap: (_) => widget.onBackgroundTap(),
      polylines: {
        if (route case final walk?)
          for (final line in walk.lines)
            google.Polyline(
              polylineId: google.PolylineId(line.id),
              points: line.points.map(googlePoint).toList(),
              color: routeLineColor(walk, line.id),
              width: line.dotted ? 10 : 15,
              patterns: line.dotted
                  ? [google.PatternItem.dot, google.PatternItem.gap(16)]
                  : const [],
            ),
      },
      markers: {
        if (hasArrow)
          google.Marker(
            markerId: const google.MarkerId('travel-position'),
            position: googlePoint(widget.position!),
            anchor: const Offset(0.5, 0.5),
            flat: true,
            rotation: widget.bearing!,
            consumeTapEvents: true,
            zIndexInt: 4,
            icon: _arrow!,
          ),
        if (widget.previewPoint case final point?)
          google.Marker(
            markerId: const google.MarkerId('preview-step'),
            position: googlePoint(point),
            consumeTapEvents: true,
            zIndexInt: 3,
            icon: google.BitmapDescriptor.defaultMarkerWithHue(
              google.BitmapDescriptor.hueViolet,
            ),
          ),
        if (route case final walk?)
          google.Marker(
            markerId: const google.MarkerId('walking-start'),
            position: googlePoint(walk.origin),
            consumeTapEvents: true,
            icon: google.BitmapDescriptor.defaultMarkerWithHue(
              google.BitmapDescriptor.hueAzure,
            ),
          ),
        for (final entry in campusPins.entries)
          if (route == null || entry.key == selected?.point)
            google.Marker(
              markerId: google.MarkerId(entry.value.first.id),
              position: googlePoint(route?.destination ?? entry.key),
              icon: google.BitmapDescriptor.defaultMarkerWithHue(
                entry.key == selected?.point
                    ? google.BitmapDescriptor.hueRed
                    : entry.value.length > 1
                    ? google.BitmapDescriptor.hueAzure
                    : google.BitmapDescriptor.hueGreen,
              ),
              zIndexInt: entry.key == selected?.point ? 2 : 1,
              consumeTapEvents: true,
              onTap: () => widget.onPin(entry.value),
            ),
      },
    );
  }
}
