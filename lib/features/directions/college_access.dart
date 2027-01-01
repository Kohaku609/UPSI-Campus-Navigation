import 'package:latlong2/latlong.dart';

import 'campus_route.dart';
import 'route_network.dart';
import 'walk_network.dart';

/// Only the external road at the gate is a driving waypoint. The walking
/// graph handles the controlled grounds in either direction.
class CollegeAccess implements RouteNetwork {
  CollegeAccess(this.roads, this.walks);

  final RouteNetwork roads;
  final WalkNetwork walks;

  @override
  CampusRoute route(LatLng origin, LatLng destination) {
    final gate = walks.collegeGate;
    if (walks.insideCollege(destination)) {
      if (walks.insideCollege(origin) || metres(origin, gate) <= 60) {
        return walks.route(origin, destination);
      }
      return CampusRoute.transfer(
        roads.route(origin, gate),
        walks.route(gate, destination),
      );
    }
    if (walks.insideCollege(origin)) {
      final drive = roads.route(gate, destination);
      if (metres(origin, gate) <= 15) return drive;
      return CampusRoute.transfer(walks.route(origin, gate), drive);
    }
    return roads.route(origin, destination);
  }

  // Reused on GPS reroutes. Once on the approach or inside the grounds
  // we can recalculate on foot even if the online provider is unavailable.
  static DrivingLookup toCollege(WalkNetwork walks, DrivingLookup lookup) {
    return (origin, destination) async {
      final gate = walks.collegeGate;
      final insideStart = walks.insideCollege(origin);
      if (walks.insideCollege(destination)) {
        if (insideStart || metres(origin, gate) <= 60) {
          return walks.route(origin, destination);
        }
        final drive = await lookup(origin, gate);
        if (metres(drive.path.last, gate) > 50) throw RouteProblem.noRoad;
        return CampusRoute.transfer(drive, walks.route(gate, destination));
      }
      if (insideStart) {
        final drive = await lookup(gate, destination);
        if (metres(drive.path.first, gate) > 50) throw RouteProblem.noRoad;
        if (metres(origin, gate) <= 15) return drive;
        return CampusRoute.transfer(walks.route(origin, gate), drive);
      }
      return lookup(origin, destination);
    };
  }
}
