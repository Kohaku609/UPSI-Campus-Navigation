import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import 'campus_route.dart';
import 'route_network.dart';
import 'segment_index.dart';
import 'travel_mode.dart';

typedef _Access = ({LatLng point, Set<int> segments});

/// Each state describes a directed segment and its allowed continuations.
/// The generator handles turn restrictions that span several OSM ways.
class DriveNetwork implements RouteNetwork {
  final _roads = SegmentIndex();

  DriveNetwork.fromJson(String source, {this.mode = TravelMode.car}) {
    final data = jsonDecode(source) as Map<String, dynamic>;
    _nodes = [
      for (final p in data['nodes'])
        LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
    ];
    _streets = List<String>.from(data['names']);
    _states = [for (final row in data['states']) List<int>.from(row)];
    final baseCount = data['baseCount'] as int;
    for (var i = 0; i < baseCount; i++) {
      final edge = _states[i];
      _roads.add(_nodes[edge[0]], _nodes[edge[1]]);
    }
    _length = [for (final s in _states) metres(_nodes[s[0]], _nodes[s[1]])];
  }

  late final List<LatLng> _nodes;
  late final List<String> _streets;
  // [from, to, street, roundabout flags, ...successors]
  late final List<List<int>> _states;
  late final List<double> _length;
  final TravelMode mode;
  static final _loaded = <TravelMode, DriveNetwork>{};

  static Future<DriveNetwork> load({TravelMode mode = TravelMode.car}) async {
    if (_loaded[mode] case final data?) return data;
    final text = await rootBundle.loadString(
      'assets/data/intercampus_drive.json',
    );
    return _loaded[mode] ??= DriveNetwork.fromJson(text, mode: mode);
  }

  int _segment(int index) =>
      _states[index][0] * _nodes.length + _states[index][1];

  _Access _snap(LatLng p) {
    var distance = 80.0;
    LatLng? nearest;
    final segments = <int>{};
    for (final i in _roads.near(p)) {
      final s = _states[i];
      final a = _nodes[s[0]], b = _nodes[s[1]];
      final q = projectOnSegment(p, a, b);
      final gap = metres(p, q);
      if (gap < distance - 0.001) {
        nearest = q;
        distance = gap;
        segments.clear();
      }
      // Keep both directions on a two-way road and all ways at a junction.
      if (nearest != null &&
          (gap - distance).abs() < 0.001 &&
          metres(nearest, q) < 0.01) {
        segments.add(i);
      }
    }
    if (nearest == null) throw RouteProblem.outside;
    return (point: nearest, segments: segments);
  }

  @override
  CampusRoute route(LatLng origin, LatLng destination) {
    if (metres(origin, destination) <= 15) throw RouteProblem.samePin;
    final start = _snap(origin), end = _snap(destination);
    if (metres(start.point, end.point) < 1) throw RouteProblem.samePin;
    final targets = end.segments.map(_segment).toSet();
    final costs = List.filled(_states.length, double.infinity);
    final previous = List.filled(_states.length, -1);
    // A* uses the straight-line distance to the snapped destination as a
    // lower bound. The graph still decides legal turns and one-way access.
    final pending = HeapPriorityQueue<({int state, double cost, double bound})>(
      (a, b) => a.bound.compareTo(b.bound),
    );
    double best = double.infinity;
    var last = -1, finish = -1;
    for (final i in start.segments) {
      final to = _nodes[_states[i][1]];
      final cost = metres(start.point, to);
      if (targets.contains(_segment(i)) && metres(end.point, to) <= cost) {
        return _build(origin, destination, start.point, end.point, [i]);
      }
      costs[i] = cost;
      pending.add((state: i, cost: cost, bound: cost + metres(to, end.point)));
    }
    // Cost is measured to the end of the directed segment. The destination
    // may be partway along the next segment, before its end node.
    while (pending.isNotEmpty) {
      final item = pending.removeFirst();
      final i = item.state;
      if (item.bound >= best) break;
      if (item.cost > costs[i]) continue;
      final row = _states[i];
      for (var k = 4; k < row.length; k++) {
        final j = row[k];
        if (targets.contains(_segment(j))) {
          final total = item.cost + metres(_nodes[row[1]], end.point);
          if (total < best) {
            best = total;
            last = i;
            finish = j;
          }
          continue;
        }
        final nextCost = item.cost + _length[j];
        if (nextCost < costs[j]) {
          costs[j] = nextCost;
          previous[j] = i;
          final bound = nextCost + metres(_nodes[_states[j][1]], end.point);
          pending.add((state: j, cost: nextCost, bound: bound));
        }
      }
    }
    if (finish < 0) throw RouteProblem.disconnected;
    final path = [finish];
    for (var i = last; i >= 0; i = previous[i]) {
      path.add(i);
    }
    return _build(
      origin,
      destination,
      start.point,
      end.point,
      path.reversed.toList(),
    );
  }

  CampusRoute _build(
    LatLng origin,
    LatLng destination,
    LatLng start,
    LatLng end,
    List<int> states,
  ) {
    final points = [start];
    final names = <String>[];
    final flags = <int>[];
    for (var i = 0; i < states.length; i++) {
      final s = _states[states[i]];
      final p = i == states.length - 1 ? end : _nodes[s[1]];
      if (metres(points.last, p) < 0.01) continue;
      points.add(p);
      names.add(_streets[s[2]]);
      flags.add(s[3]);
    }
    return CampusRoute(
      origin,
      destination,
      points,
      names,
      driveFlags: flags,
      mode: mode,
    );
  }
}
