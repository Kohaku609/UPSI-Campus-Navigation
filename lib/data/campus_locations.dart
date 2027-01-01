import '../core/campus.dart';
import '../core/campus_place.dart';
import 'ksajs_locations.dart';
import 'ksas_locations.dart';

List<CampusPlace> locationsFor(Campus campus) => switch (campus) {
  Campus.ksajs => ksajsLocations,
  Campus.ksas => ksasLocations,
};
