import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../core/app_theme.dart';
import '../../core/campus_place.dart';
import '../directions/campus_route.dart';
import '../map/local_campus_layer.dart';
import '../map/map_points.dart';

/// Read-only view of the real campus geometry. No network calls or gestures.
class LocationPreview extends StatelessWidget {
  const LocationPreview({
    super.key,
    required this.place,
    required this.route,
    required this.onOpen,
  });
  final CampusPlace place;
  final CampusRoute? route;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final walk = route;
    return Semantics(
      button: true,
      label: walk == null ? 'Expand campus map' : 'Expand route',
      child: Material(
        color: AppTheme.mint,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 195,
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: ExcludeSemantics(
                  child: FlutterMap(
                    key: ObjectKey(walk),
                    options: MapOptions(
                      initialCenter: place.point,
                      initialZoom: 17.1,
                      initialCameraFit: walk == null
                          ? null
                          : CameraFit.bounds(
                              bounds: LatLngBounds.fromPoints(walk.bounds),
                              padding: const EdgeInsets.fromLTRB(
                                30,
                                42,
                                30,
                                34,
                              ),
                              maxZoom: 18,
                            ),
                      backgroundColor: AppTheme.mint,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      if (walk?.online == true) const PeninsulaOverview(),
                      if (walk?.online != true || walk!.length < 30000)
                        LocalCampusLayer(
                          campus: place.campus,
                          intercampus: walk?.driving ?? false,
                        ),
                      if (walk != null)
                        RouteLineLayer(route: walk, compact: true),
                      MarkerLayer(
                        markers: [
                          if (walk != null)
                            Marker(
                              point: walk.origin,
                              width: 15,
                              height: 15,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  border: Border.all(
                                    color: AppTheme.blue,
                                    width: 4,
                                  ),
                                ),
                              ),
                            ),
                          Marker(
                            point: walk?.destination ?? place.point,
                            alignment: Alignment.topCenter,
                            width: 42,
                            height: 42,
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: Color(0xFFD74844),
                              size: 42,
                              shadows: [
                                Shadow(color: Colors.white, blurRadius: 4),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                bottom: 6,
                left: 8,
                child: Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(
                    backgroundColor: Color(0xECFFFFFF),
                    color: AppTheme.ink,
                    fontSize: 10,
                  ),
                ),
              ),
              const Positioned(
                top: 10,
                right: 10,
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.blue,
                  radius: 16,
                  child: Icon(Icons.open_in_full_rounded, size: 17),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(onTap: onOpen),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
