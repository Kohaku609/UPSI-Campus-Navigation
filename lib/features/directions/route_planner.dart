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

/// Both the details preview and the full map use the same mode decision.
/// GPS can also start on the connecting road between the campus extracts.
Future<RouteSession> routeTo({
  required CampusPlace destination,
  required LatLng origin,
  CampusPlace? start,
  DateTime? originAt,
  DrivingLookup? lookup,
  String? previewName,
}) async {
  final campus = destination.campus;
  final local = (start?.campus ?? campusAt(origin)) == campus;
  if (start != null || upsiArea.contains(origin)) {
    final RouteNetwork network = local
        ? await WalkNetwork.forCampus(campus)
        : CollegeAccess(
            await DriveNetwork.load(),
            await WalkNetwork.forCampus(Campus.ksas),
          );
    try {
      return RouteSession(
        network,
        origin,
        destination.point,
        startName: start?.name,
        originAt: originAt,
      );
    } on RouteProblem catch (problem) {
      if (start != null || local || problem == RouteProblem.samePin) rethrow;
    }
  }
  final provider = lookup ?? MalaysiaDrive.instance.route;
  final drive = destination.collegeAccess
      ? CollegeAccess.toCollege(
          await WalkNetwork.forCampus(Campus.ksas),
          provider,
        )
      : provider;
  final result = await drive(origin, destination.point);
  return RouteSession.online(
    result,
    drive,
    startName: previewName,
    originAt: originAt,
  );
}
