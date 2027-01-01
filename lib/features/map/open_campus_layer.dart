import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/app_theme.dart';
import '../../core/campus_place.dart';
import '../../core/campus.dart';
import '../../core/place_badge.dart';
import '../directions/campus_route.dart';
import 'follow_camera.dart';
import 'local_campus_layer.dart';
import 'map_credits.dart';
import 'map_points.dart';
import 'satellite_detail_layer.dart';
import 'travel_marker.dart';

/// Pratonton untuk projek akademik tanpa kunci Google Maps.
/// Sumber dan lesen kedua-dua lapisan dipaparkan di atas peta.
class OpenCampusLayer extends StatefulWidget {
  const OpenCampusLayer({
    super.key,
    required this.campus,
    required this.controller,
    required this.satellite,
    required this.selected,
    required this.initialCenter,
    required this.initialZoom,
    required this.position,
    required this.onPin,
    required this.onBackgroundTap,
    this.route,
    this.previewPoint,
    this.previewDriving = false,
    this.bearing,
    this.motion,
    this.simulated = false,
    this.offline = false,
  });

  final Campus campus;
  final MapController controller;
  final bool satellite;
  final CampusPlace? selected;
  final LatLng initialCenter;
  final double initialZoom;
  final LatLng? position;
  final ValueChanged<List<CampusPlace>> onPin;
  final VoidCallback onBackgroundTap;
  final CampusRoute? route;
  final LatLng? previewPoint;
  final bool previewDriving;
  final double? bearing;
  final FollowCamera? motion;
  final bool simulated;
  final bool offline;

  @override
  State<OpenCampusLayer> createState() => _OpenCampusLayerState();
}

class _OpenCampusLayerState extends State<OpenCampusLayer> {
  static const _street = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _satellite =
      'https://tiles.maps.eox.at/wmts/1.0.0/s2cloudless-2024_3857/default/g/{z}/{y}/{x}.jpg';

  bool _failed = false;
  int _attempt = 0;
  (Campus, int, CampusPlace?, bool)? _pinKey;
  late MarkerLayer _pins;
  RouteLineLayer? _routeLine;

  MarkerLayer _visiblePins(double zoom) {
    // flutter_map invalidates its projection cache whenever the MarkerLayer
    // widget changes. Retain the actual layer while the user pans.
    final key = (
      widget.campus,
      (zoom * 4).round(),
      widget.selected,
      widget.satellite,
    );
    if (key != _pinKey) {
      final groups = visiblePins(widget.campus, key.$2 / 4, widget.selected);
      final labels = widget.satellite && key.$2 >= 70
          ? spacedPinLabels(groups, key.$2 / 4, widget.selected)
          : const <LatLng>{};
      _pins = MarkerLayer(
        rotate: true,
        markers: [
          for (final entry in groups.entries)
            if (entry.key != widget.selected?.point)
              _pin(
                entry.key,
                entry.value,
                false,
                label: labels.contains(entry.key),
              ),
          if (widget.selected case final place?)
            _pin(
              place.point,
              groups[place.point]!,
              true,
              label: labels.contains(place.point),
            ),
        ],
      );
      _pinKey = key;
    }
    return _pins;
  }

  Widget _line(CampusRoute route) {
    if (_routeLine?.route != route) _routeLine = RouteLineLayer(route: route);
    return _routeLine!;
  }

  @override
  void didUpdateWidget(OpenCampusLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.satellite != widget.satellite ||
        oldWidget.offline != widget.offline) {
      _failed = false;
      _attempt++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final foreground = <Widget>[
      if (widget.route case final route?)
        _line(route)
      else
        Builder(builder: (context) => _visiblePins(MapCamera.of(context).zoom)),
      if (widget.route != null ||
          widget.position != null ||
          widget.previewPoint != null)
        Builder(
          builder: (context) {
            final camera = MapCamera.of(context);
            final moving = widget.motion?.moving ?? false;
            return MarkerLayer(
              rotate: true,
              markers: [
                if (widget.route case final route?)
                  Marker(
                    point: route.origin,
                    width: 20,
                    height: 20,
                    child: Semantics(
                      label: 'Starting point',
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: AppTheme.blue, width: 5),
                        ),
                      ),
                    ),
                  ),
                if (widget.route != null && widget.selected != null)
                  _pin(
                    widget.route!.destination,
                    pinsFor(widget.campus)[widget.selected!.point]!,
                    true,
                  ),
                if (widget.previewPoint case final point?)
                  Marker(
                    point: point,
                    width: 36,
                    height: 36,
                    child: Semantics(
                      label: 'Preview step',
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.blue,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [AppTheme.shadow],
                        ),
                        child: Icon(
                          widget.previewDriving
                              ? Icons.directions_car_rounded
                              : Icons.directions_walk_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                if (widget.position case final position?)
                  Marker(
                    point: position,
                    width: 44,
                    height: 44,
                    rotate: false,
                    child: TravelMarker(
                      bearing: moving && widget.bearing != null
                          ? (-camera.rotation) % 360
                          : widget.bearing,
                      simulated: widget.simulated,
                    ),
                  ),
              ],
            );
          },
        ),
    ];
    final attempt = _attempt;
    final satellite = widget.satellite;
    final regional = widget.route?.online == true;
    final local = !satellite && (widget.offline || (_failed && !regional));
    return Stack(
      fit: StackFit.expand,
      children: [
        FlutterMap(
          mapController: widget.controller,
          options: MapOptions(
            initialCenter: widget.initialCenter,
            initialZoom: widget.initialZoom,
            backgroundColor: AppTheme.mint,
            minZoom: 3,
            maxZoom: 20,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, _) => widget.onBackgroundTap(),
          ),
          children: [
            if (regional && !satellite) const PeninsulaOverview(),
            if (local)
              LocalCampusLayer(
                campus: widget.campus,
                intercampus: widget.route?.driving ?? false,
              )
            else if (!satellite)
              TileLayer(
                key: ValueKey(attempt),
                urlTemplate: _street,
                userAgentPackageName: 'my.edu.upsi.upsi_campus_navigation',
                maxNativeZoom: 19,
                panBuffer: 0,
                evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                errorTileCallback: (_, _, _) {
                  if (mounted && !_failed && attempt == _attempt) {
                    setState(() => _failed = true);
                  }
                },
              ),
            if (satellite) ...[
              // Only request global imagery when the screen extends outside
              // our georeferenced campus image. A tile error there must never
              // remove the local photograph or pins.
              Builder(
                builder: (context) {
                  if (upsiArea.containsBounds(
                        MapCamera.of(context).visibleBounds,
                      ) ||
                      _failed ||
                      widget.offline) {
                    return const SizedBox.shrink();
                  }
                  return TileLayer(
                    key: ValueKey(attempt),
                    urlTemplate: _satellite,
                    userAgentPackageName: 'my.edu.upsi.upsi_campus_navigation',
                    maxNativeZoom: 14,
                    panBuffer: 0,
                    errorTileCallback: (_, _, _) {
                      if (mounted && !_failed && attempt == _attempt) {
                        setState(() => _failed = true);
                      }
                    },
                  );
                },
              ),
              OverlayImageLayer(
                overlayImages: [
                  OverlayImage(
                    bounds: upsiArea,
                    filterQuality: FilterQuality.high,
                    imageProvider: const AssetImage(
                      'assets/data/upsi_2026.png',
                    ),
                  ),
                ],
              ),
              Builder(
                builder: (context) {
                  final camera = MapCamera.of(context);
                  if (camera.zoom < 14.5 ||
                      !camera.visibleBounds.isOverlapping(upsiArea)) {
                    return const SizedBox.shrink();
                  }
                  return const SatelliteDetailLayer();
                },
              ),
            ],
            ...foreground,
            Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 6),
                child: Builder(
                  builder: (context) {
                    final bounds = MapCamera.of(context).visibleBounds;
                    return MapCredits(
                      satellite: satellite,
                      offline: local,
                      recent: satellite && bounds.isOverlapping(upsiArea),
                      global:
                          satellite &&
                          !widget.offline &&
                          !_failed &&
                          !upsiArea.containsBounds(bounds),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
        if (_failed && !satellite)
          Positioned(
            left: 12,
            bottom: 44,
            child: FilledButton.icon(
              onPressed: () => setState(() {
                _attempt++;
                _failed = false;
              }),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry map'),
            ),
          ),
      ],
    );
  }

  Marker _pin(
    LatLng point,
    List<CampusPlace> places,
    bool selected, {
    bool label = false,
  }) {
    final main = selected
        ? widget.selected!
        : places.firstWhere((p) => !p.approximate, orElse: () => places.first);
    final color = selected
        ? const Color(0xFFD84641)
        : categoryColor(main.category);
    return Marker(
      key: ValueKey(point),
      point: point,
      width: 46,
      height: 48,
      alignment: Alignment.topCenter,
      child: Semantics(
        button: true,
        label: places.map((place) => place.name).join(', '),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onPin(places),
          child: Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              if (label)
                Positioned(
                  top: -23,
                  left: -20,
                  right: -20,
                  child: Center(
                    child: ExcludeSemantics(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: selected ? color : const Color(0xEE122B40),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white70),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          child: Text(
                            main.id,
                            textScaler: TextScaler.noScaling,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              height: 1.25,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 25,
                child: Transform.rotate(
                  angle: 0.7854,
                  child: const SizedBox.square(
                    dimension: 16,
                    child: ColoredBox(color: Colors.white),
                  ),
                ),
              ),
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33102338),
                      offset: Offset(0, 3),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: !selected && places.any((p) => p.point != point)
                    ? Text(
                        '${places.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      )
                    : Icon(main.icon, color: Colors.white, size: 18),
              ),
              if (places.length > 1 &&
                  (selected || places.every((p) => p.point == point)))
                Positioned(
                  right: 0,
                  top: 0,
                  child: CircleAvatar(
                    backgroundColor: AppTheme.ink,
                    radius: places.length >= 10 ? 10 : 8,
                    child: Text(
                      '${places.length}',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
