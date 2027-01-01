import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../core/campus.dart';
import 'campus_route.dart';

import 'route_network.dart';
import 'segment_index.dart';

typedef _Edge = ({int a, int b, String road});
typedef _Arc = ({int to, double cost, String road});
typedef _Snap = ({_Edge edge, LatLng point});

/// A campus-only graph. Its vertices are OSM nodes, not building centres.
class WalkNetwork implements RouteNetwork {
  final _roads = SegmentIndex();

  WalkNetwork.fromJson(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    for (final p in json['nodes'] as List) {
      _points.add(LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()));
      _adjacent.add([]);
    }
    if (json['college'] case final Map<String, dynamic> college) {
      _firstCollegeEdge = college['firstEdge'] as int;
      _gate = _points[college['gate'] as int];
      _area = [
        for (final p in college['area'] as List)
          LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
      ];
    }
    for (final row in json['edges'] as List) {
      final edge = (a: row[0] as int, b: row[1] as int, road: row[2] as String);
      _edges.add(edge);
      _roads.add(_points[edge.a], _points[edge.b]);
      final cost = metres(_points[edge.a], _points[edge.b]);
      _adjacent[edge.a].add((to: edge.b, cost: cost, road: edge.road));
      _adjacent[edge.b].add((to: edge.a, cost: cost, road: edge.road));
    }
  }

  final _points = <LatLng>[];
  final _edges = <_Edge>[];
  final _adjacent = <List<_Arc>>[];
  static final _loaded = <Campus, WalkNetwork>{};
  static Future<WalkNetwork> forCampus(Campus campus) async {
    if (_loaded[campus] case final graph?) return graph;
    final text = await rootBundle.loadString(
      'assets/data/${campus.name}_walk.json',
    );
    return _loaded[campus] ??= WalkNetwork.fromJson(text);
  }

  int? _firstCollegeEdge;
  LatLng? _gate;
  LatLng get collegeGate => _gate ?? (throw RouteProblem.disconnected);
  List<LatLng> _area = const [];

  // Ray crossing test for the OSM residential boundary. On either side
  // of the fence the closest road may be on the wrong side.
  bool insideCollege(LatLng position) {
    var inside = false;
    for (int i = 0, j = _area.length - 1; i < _area.length; j = i++) {
      final a = _area[i], b = _area[j];
      final y = position.latitude;
      if ((a.latitude > y) == (b.latitude > y)) continue;
      final x =
          a.longitude +
          (y - a.latitude) *
              (b.longitude - a.longitude) /
              (b.latitude - a.latitude);
      if (position.longitude < x) inside = !inside;
    }
    return inside;
  }

  _Snap _snap(LatLng position) {
    final internal = insideCollege(position);
    final boundary = _firstCollegeEdge;
    _Snap? best;
    var limit = 80.0;
    for (final i in _roads.near(position)) {
      if (boundary != null && (i >= boundary) != internal) continue;
      final edge = _edges[i];
      final p = projectOnSegment(position, _points[edge.a], _points[edge.b]);
      final distance = metres(p, position);
      if (distance < limit) {
        best = (point: p, edge: edge);
        limit = distance;
      }
    }
    if (best == null) throw RouteProblem.outside;
    return best;
  }

  @override
  CampusRoute route(LatLng origin, LatLng destination) {
    if (metres(origin, destination) <= 15) throw RouteProblem.samePin;
    final start = _snap(origin);
    final end = _snap(destination);
    if (start.edge == end.edge) {
      final same = metres(start.point, end.point) < 0.1;
      return CampusRoute(
        origin,
        destination,
        [start.point, if (!same) end.point],
        [if (!same) start.edge.road],
      );
    }

    // Dijkstra starts at the projected position, with both directions of
    // the first segment available. The final partial edge is counted too.
    final costs = List.filled(_points.length, double.infinity);
    final previous = List.filled(_points.length, -1);
    final streets = List.filled(_points.length, '');
    final queue = HeapPriorityQueue<({int node, double cost})>(
      (a, b) => a.cost.compareTo(b.cost),
    );
    for (final node in [start.edge.a, start.edge.b]) {
      costs[node] = metres(start.point, _points[node]);
      streets[node] = start.edge.road;
      queue.add((node: node, cost: costs[node]));
    }
    var last = -1;
    var best = double.infinity;
    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      if (current.cost >= best) break;
      final node = current.node;
      if (current.cost > costs[node]) continue;
      if (node == end.edge.a || node == end.edge.b) {
        final total = current.cost + metres(_points[node], end.point);
        if (total < best) {
          last = node;
          best = total;
        }
      }
      for (final arc in _adjacent[node]) {
        final cost = current.cost + arc.cost;
        if (cost >= costs[arc.to]) continue;
        costs[arc.to] = cost;
        previous[arc.to] = node;
        streets[arc.to] = arc.road;
        queue.add((node: arc.to, cost: cost));
      }
    }
    if (last < 0) throw RouteProblem.disconnected;
    final nodes = <int>[];
    for (var node = last; node != -1; node = previous[node]) {
      nodes.add(node);
    }
    final path = [start.point];
    final names = <String>[];
    void add(LatLng point, String road) {
      if (metres(path.last, point) < 0.1) return;
      path.add(point);
      names.add(road);
    }

    for (final node in nodes.reversed) {
      add(_points[node], streets[node]);
    }
    add(end.point, end.edge.road);
    return CampusRoute(origin, destination, path, names);
  }
}
