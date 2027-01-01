import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../data/northern_border.dart';
import 'campus_route.dart';
import 'route_network.dart';
import 'travel_mode.dart';

/// Approximate regional bounds, not a country or GPS verification service.
bool needsSeaTransfer(LatLng p) =>
    p.longitude >= 109.45 &&
    p.longitude <= 119.5 &&
    p.latitude >= 0.8 &&
    p.latitude <= 7.5;

bool inPeninsulaRegion(LatLng p) =>
    p.latitude >= 1.2 &&
    p.latitude <= 6.85 &&
    p.longitude >= 99.5 &&
    p.longitude <= 104.7;

class MalaysiaDrive {
  MalaysiaDrive({this.request = _get});
  static final instance = MalaysiaDrive();
  final Future<String> Function(Uri uri) request;
  static final _clock = Stopwatch()..start();
  static int _nextSlot = 0;

  static Future<String> _get(Uri url) async {
    // FOSSGIS demo service: no more than one request per second, even
    // when planning and recalculation are initiated at the same time.
    final delay = _nextSlot - _clock.elapsedMilliseconds;
    if (delay > 0) {
      await Future<void>.delayed(Duration(milliseconds: delay));
      return _get(url);
    }
    _nextSlot = _clock.elapsedMilliseconds + 1100;
    final client = http.Client();
    try {
      final result = await client
          .get(
            url,
            headers: {
              'User-Agent':
                  'UPSI-Campus-Navigation/0.4.8 (FYP; my.edu.upsi.upsi_campus_navigation)',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (result.statusCode != 200 && result.statusCode != 400) {
        throw RouteProblem.connection;
      }
      return utf8.decode(result.bodyBytes);
    } finally {
      client.close();
    }
  }

  Future<CampusRoute> route(
    LatLng from,
    LatLng to, {
    TravelMode mode = TravelMode.car,
  }) async {
    if (needsSeaTransfer(from)) throw RouteProblem.overseas;
    if (!inPeninsulaRegion(from)) throw RouteProblem.beyondMalaysia;
    if (metres(from, to) < 15) throw RouteProblem.samePin;
    String pair(LatLng p) =>
        '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}';
    Future<CampusRoute> fetch(List<LatLng> points) async {
      final coords = points.map(pair).join(';');
      final url = Uri.https(
        'routing.openstreetmap.de',
        '/routed-${mode.profile}/route/v1/driving/$coords',
        {
          'steps': 'true',
          'overview': 'false',
          'geometries': 'geojson',
          'skip_waypoints': 'true',
          'generate_hints': 'false',
        },
      );
      try {
        final body = await request(url);
        return await compute(_decode, (body, from, to, mode));
      } on RouteProblem {
        rethrow;
      } catch (_) {
        throw RouteProblem.connection;
      }
    }

    // Some fastest routes from Kelantan cross Thailand twice. Retry via
    // the Machang–Jeli road, never display a rejected route as a fallback.
    try {
      return await fetch([from, to]);
    } on RouteProblem catch (problem) {
      if (problem != RouteProblem.border || from.longitude < 101.7) rethrow;
      return fetch([from, const LatLng(5.771964, 102.175968), to]);
    }
  }
}

CampusRoute _decode((String, LatLng, LatLng, TravelMode) args) {
  final (body, from, to, mode) = args;
  final result = jsonDecode(body) as Map<String, dynamic>;
  if (result['code'] == 'NoRoute' || result['code'] == 'NoSegment') {
    throw RouteProblem.noRoad;
  }
  if (result['code'] != 'Ok') throw RouteProblem.connection;
  final data = (result['routes'] as List).first;
  final seconds = (data['duration'] as num).toDouble();
  final distance = (data['distance'] as num).toDouble();
  if (!distance.isFinite ||
      !seconds.isFinite ||
      distance <= 0 ||
      seconds <= 0) {
    throw RouteProblem.noRoad;
  }
  final path = <LatLng>[];
  final names = <String>[];
  final turns = <({RouteAction action, String text, int at})>[];
  for (final leg in data['legs'] as List) {
    for (final step in leg['steps'] as List) {
      final maneuver = step['maneuver'];
      final type = maneuver['type'] as String;
      if (type == 'arrive') continue;
      final name = (step['name'] as String? ?? '').trim();
      if (RegExp(r'[\u0E00-\u0E7F]').hasMatch(name)) throw RouteProblem.border;
      final line = step['geometry']['coordinates'] as List;
      if (line.isEmpty) throw RouteProblem.noRoad;
      final at = path.isEmpty ? 0 : path.length - 1;
      for (final coord in line) {
        final p = LatLng(
          (coord[1] as num).toDouble(),
          (coord[0] as num).toDouble(),
        );
        if (!inPeninsulaRegion(p)) throw RouteProblem.noRoad;
        if (path.isNotEmpty) {
          if (p == path.last) continue;
          if (identical(coord, line.first) && metres(path.last, p) > 5) {
            throw RouteProblem.noRoad;
          }
          names.add(name);
        }
        path.add(p);
      }
      if (path.length - 1 == at) continue;
      final (action, text) = _instruction(
        type,
        maneuver,
        name,
        step['mode'] == 'ferry',
      );
      turns.add((action: action, text: text, at: at));
    }
  }
  if (path.length < 2 ||
      turns.isEmpty ||
      metres(path.first, from) > 300 ||
      metres(path.last, to) > 250) {
    throw RouteProblem.noRoad;
  }
  if (_crossesThailand(path)) throw RouteProblem.border;
  return CampusRoute(
    from,
    to,
    path,
    names,
    driveSeconds: seconds,
    mode: mode,
    roadDistance: distance,
    turns: turns,
  );
}

/// Test against the shared land border, allowing for generalised bends.
/// Ignore very short excursions near the border on this small-scale dataset.
bool _crossesThailand(List<LatLng> path) {
  var travelled = 0.0;
  LatLng? previous;
  for (final p in path) {
    final x = p.longitude, y = p.latitude;
    if (y < 5.6 || x < northernBorder.last.$1 || x > northernBorder.first.$1) {
      previous = null;
      travelled = 0;
      continue;
    }
    var north = false;
    for (var i = 1; i < northernBorder.length; i++) {
      final (x1, y1) = northernBorder[i - 1];
      final (x2, y2) = northernBorder[i];
      if ((x1 > x) != (x2 > x) && y > y1 + (y2 - y1) * (x - x1) / (x2 - x1)) {
        north = !north;
      }
    }
    if (!north) {
      previous = null;
      travelled = 0;
    } else {
      if (previous != null) travelled += metres(previous, p);
      if (travelled > 4000) return true;
      previous = p;
    }
  }
  return false;
}

(RouteAction, String) _instruction(
  String type,
  dynamic maneuver,
  String name,
  bool ferry,
) {
  final modifier = maneuver['modifier'] as String? ?? '';
  final side = modifier.endsWith('left')
      ? 'left'
      : modifier.endsWith('right')
      ? 'right'
      : '';
  final direction = side == 'left'
      ? RouteAction.left
      : side == 'right'
      ? RouteAction.right
      : RouteAction.straight;
  final onto = name.isEmpty ? '' : ' onto $name';
  final road = name.isEmpty ? '' : ' on $name';
  if (ferry) {
    return (
      RouteAction.straight,
      'Take the ferry${name.isEmpty ? "" : " · $name"}',
    );
  }
  if (type == 'depart') return (RouteAction.straight, 'Continue$road');
  if (type.startsWith('exit ')) {
    return (RouteAction.roundabout, 'Exit the roundabout$onto');
  }
  if (type.contains('roundabout') || type == 'rotary') {
    final exit = maneuver['exit'];
    return (
      RouteAction.roundabout,
      exit == null
          ? 'Enter the roundabout'
          : 'Take exit $exit at the roundabout',
    );
  }
  if (modifier == 'uturn') return (RouteAction.right, 'Make a U-turn$onto');
  if (type == 'merge' || type == 'on ramp') {
    return (direction, 'Merge${side.isEmpty ? "" : " $side"}$onto');
  }
  if (type == 'off ramp') {
    return (
      direction,
      'Take the exit${side.isEmpty ? "" : " on the $side"}$onto',
    );
  }
  if (side.isEmpty || type == 'new name') {
    return (RouteAction.straight, 'Continue$road');
  }
  if (type == 'fork') return (direction, 'Keep $side$onto');
  return (direction, 'Turn $modifier$onto');
}
