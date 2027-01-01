import 'package:flutter/animation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../directions/campus_route.dart';
import '../directions/travel_heading.dart';

/// The Google controller animates natively. On flutter_map, interpolate short
/// movements only. Recentring from an overview jumps straight to the fix.
class FollowCamera {
  FollowCamera(this._map, TickerProvider vsync)
    : _ticker = AnimationController(vsync: vsync) {
    _ticker.addListener(_frame);
  }

  final MapController _map;
  final AnimationController _ticker;
  late LatLng _from, _to;
  late double _zoom, _rotation, _turn;

  bool get moving => _ticker.isAnimating;
  void stop() => _ticker.stop();
  void dispose() => _ticker.dispose();

  void move(
    LatLng target,
    double zoom,
    double bearing, {
    required bool smooth,
  }) {
    stop();
    final camera = _map.camera;
    if (!smooth || camera.zoom != zoom || metres(camera.center, target) > 100) {
      _map.moveAndRotate(target, zoom, -bearing);
      return;
    }
    _from = camera.center;
    _to = target;
    _zoom = zoom;
    _rotation = camera.rotation;
    _turn = angleChange(_rotation, -bearing);
    _ticker.duration = const Duration(milliseconds: 420);
    _ticker.forward(from: 0);
  }

  void _frame() {
    final t = _ticker.value;
    _map.moveAndRotate(
      LatLng(
        _from.latitude + (_to.latitude - _from.latitude) * t,
        _from.longitude + (_to.longitude - _from.longitude) * t,
      ),
      _zoom,
      (_rotation + _turn * t) % 360,
    );
  }
}
