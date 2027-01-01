import 'package:latlong2/latlong.dart';

import 'campus_route.dart';

enum RouteProblem implements Exception {
  outside(
    'This start is outside the mapped area or too far from a mapped road. Choose a campus starting point to preview a route.',
  ),
  samePin('You are already near this pin. Choose a different starting point.'),
  disconnected('No connected route was found. Try another starting point.'),
  connection(
    'Could not reach the driving service. Check your internet connection and try My location again.',
  ),
  noRoad(
    'No connected driving route was found near this position. Try again near a public road.',
  ),
  overseas(
    'There is no direct road to UPSI across the sea. Preview the drive after landing or use My location in Peninsular Malaysia.',
  ),
  border(
    'A route within Malaysia could not be confirmed. Try another starting point.',
  ),
  beyondMalaysia(
    'Choose a GPS location in Malaysia or a campus starting point.',
  );

  const RouteProblem(this.message);
  final String message;
}

abstract interface class RouteNetwork {
  CampusRoute route(LatLng origin, LatLng destination);
}

typedef DrivingLookup =
    Future<CampusRoute> Function(LatLng origin, LatLng destination);
