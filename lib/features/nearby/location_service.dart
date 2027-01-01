import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/campus_place.dart';
import '../../core/campus.dart';
import '../../data/campus_locations.dart';

enum LocationProblem implements Exception {
  disabled('Turn on Location in Android settings, then try again.'),
  denied('Location access was denied. Allow access to use your position.'),
  blocked('Allow location access in the app settings, then try again.'),
  approximate(
    'Enable Precise location in Android app permissions, then try again.',
  ),
  weak('GPS accuracy is too low. Move into the open and try again.'),
  unavailable('Unable to get a location. Move to an open area and try again.');

  const LocationProblem(this.message);
  final String message;
}

typedef Coordinates = ({double latitude, double longitude});
typedef NearbyPlace = ({CampusPlace place, double metres});

/// Android may report a zero heading when the device has no course fix.
/// Keep course optional so a missing value never turns the map north.
class LocationFix {
  const LocationFix(
    this.coordinates, {
    this.accuracy = 0,
    this.course,
    this.time,
  });

  factory LocationFix.fromPosition(Position p) {
    final hasCourse =
        p.speed >= 1 &&
        p.heading >= 0 &&
        p.heading < 360 &&
        p.headingAccuracy > 0 &&
        p.headingAccuracy <= 30;
    return LocationFix(
      (latitude: p.latitude, longitude: p.longitude),
      accuracy: p.accuracy,
      time: p.timestamp,
      course: hasCourse ? p.heading : null,
    );
  }

  final Coordinates coordinates;
  final double accuracy;
  final double? course;
  final DateTime? time;

  static const maxAge = Duration(seconds: 10);

  static bool expired(DateTime? stamp, DateTime now) {
    if (stamp == null) return false;
    final age = now.difference(stamp);
    return age.isNegative || age >= maxAge;
  }

  bool usable(DateTime now, {double limit = 20}) {
    if (expired(time, now) || (time != null && !(accuracy > 0))) return false;
    return accuracy >= 0 &&
        accuracy <= limit &&
        coordinates.latitude.abs() <= 90 &&
        coordinates.longitude.abs() <= 180 &&
        (coordinates.latitude != 0 || coordinates.longitude != 0);
  }
}

class LocationService {
  const LocationService();

  // This only changes the label. The GPS fix always comes from Android.
  Future<bool> isEmulator() async {
    try {
      return await const MethodChannel(
            'upsi/device',
          ).invokeMethod<bool>('isEmulator') ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  // Bacaan sekali sahaja. Tiada penjejakan di latar belakang.
  Future<LocationFix> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationProblem.disabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationProblem.blocked;
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw LocationProblem.denied;
    }
    try {
      if (await Geolocator.getLocationAccuracy() ==
          LocationAccuracyStatus.reduced) {
        throw LocationProblem.approximate;
      }
      return await firstReliable(updates());
    } on LocationServiceDisabledException {
      throw LocationProblem.disabled;
    }
  }

  // Apply the timeout after filtering so a stream of poor fixes cannot
  // extend the wait indefinitely. first cancels the temporary subscription.
  static Future<LocationFix> firstReliable(Stream<LocationFix> stream) async {
    final timer = Stopwatch()..start();
    try {
      return await stream
          .where(
            (f) => f.usable(
              DateTime.now(),
              limit: timer.elapsed < const Duration(seconds: 8) ? 12 : 20,
            ),
          )
          .timeout(const Duration(seconds: 25))
          .first;
    } on TimeoutException {
      throw LocationProblem.weak;
    } on StateError {
      throw LocationProblem.unavailable;
    }
  }

  Stream<LocationFix> updates() => Geolocator.getPositionStream(
    locationSettings: AndroidSettings(
      // Keep precise GPS usable without enabling Google's network accuracy.
      forceLocationManager: true,
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
      intervalDuration: const Duration(seconds: 1),
    ),
  ).map(LocationFix.fromPosition);

  Future<bool> settings(LocationProblem problem) {
    if (problem == LocationProblem.disabled) {
      return Geolocator.openLocationSettings();
    }
    return Geolocator.openAppSettings();
  }
}

// Jarak garis lurus dari peranti, bukan panjang laluan pejalan kaki.
List<NearbyPlace> nearestFacilities(
  Coordinates origin, {
  Campus campus = Campus.ksajs,
}) {
  final results = [
    for (final place in locationsFor(campus))
      if (place.category != Category.faculty &&
          (place.category != Category.office || place.isCampusPolice) &&
          place.category != Category.block &&
          place.category != Category.college)
        (
          place: place,
          metres: Geolocator.distanceBetween(
            origin.latitude,
            origin.longitude,
            place.latitude,
            place.longitude,
          ),
        ),
  ];
  results.sort((a, b) => a.metres.compareTo(b.metres));
  return results;
}

String distanceLabel(double metres) => metres < 1000
    ? '${metres.round()} m'
    : '${(metres / 1000).toStringAsFixed(1)} km';
