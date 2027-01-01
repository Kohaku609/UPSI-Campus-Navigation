import 'package:latlong2/latlong.dart';

import '../../core/campus.dart';
import '../../core/campus_place.dart';
import '../map/map_points.dart';
import 'college_access.dart';
import 'drive_network.dart';
import 'malaysia_drive.dart';
import 'route_network.dart';
import 'route_session.dart';
import 'walk_network.dart';
import 'travel_mode.dart';

/// Both the details preview and the full map use the same mode decision.
/// GPS can also start on the connecting road between the campus extracts.
Future<RouteSession> routeTo({
  required CampusPlace destination,
  required LatLng origin,
  CampusPlace? start,
  DateTime? originAt,
  DrivingLookup? lookup,
  String? previewName,
  TravelMode mode = TravelMode.automatic,
}) async {
  final campus = destination.campus;
  final local = (start?.campus ?? campusAt(origin)) == campus;
  final walking =
      mode == TravelMode.walking || (mode == TravelMode.automatic && local);
  final useLocal =
      mode != TravelMode.bicycle && (mode != TravelMode.walking || local);
  if (useLocal && (start != null || upsiArea.contains(origin))) {
    final RouteNetwork network = walking
        ? await WalkNetwork.forCampus(campus)
        : CollegeAccess(
            await DriveNetwork.load(
              mode: mode == TravelMode.motorcycle ? mode : TravelMode.car,
            ),
            await WalkNetwork.forCampus(Campus.ksas),
          );
    try {
      return RouteSession(
        network,
        origin,
        destination.point,
        startName: start?.name,
        originAt: originAt,
        requestedMode: mode,
      );
    } on RouteProblem catch (problem) {
      if (mode == TravelMode.automatic && (start != null || local) ||
          problem == RouteProblem.samePin) {
        rethrow;
      }
    }
  }
  final provider =
      lookup ??
      (from, to) => MalaysiaDrive.instance.route(
        from,
        to,
        mode: mode == TravelMode.automatic ? TravelMode.car : mode,
      );
  final drive = destination.collegeAccess || mode != TravelMode.automatic
      ? CollegeAccess.toCollege(
          await WalkNetwork.forCampus(Campus.ksas),
          provider,
        )
      : provider;
  final result = await drive(origin, destination.point);
  return RouteSession.online(
    result,
    drive,
    startName: start?.name ?? previewName,
    originAt: originAt,
    requestedMode: mode,
  );
}
