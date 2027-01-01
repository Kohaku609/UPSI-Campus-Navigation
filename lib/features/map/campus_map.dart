import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/campus_place.dart';
import '../../core/campus.dart';
import '../directions/route_session.dart';
import '../nearby/location_service.dart';
import 'campus_map_page.dart';

/// Semua pintu masuk membuka skrin Flutter yang sama dalam aplikasi.
class CampusMap {
  const CampusMap({
    this.campus = Campus.ksajs,
    this.location = const LocationService(),
  });

  final Campus campus;
  final LocationService location;
  static const _channel = MethodChannel('upsi/maps');

  // Android hanya menghantar status konfigurasi. Kunci kekal di bahagian Android.
  Future<bool> googleConfigured() async {
    try {
      return await _channel.invokeMethod<bool>('isConfigured') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> open(BuildContext context, [CampusPlace? place]) =>
      _show(context, place, false);

  Future<void> directions(
    BuildContext context,
    CampusPlace place, {
    RouteSession? walk,
  }) => _show(context, place, true, walk);

  Future<void> _show(
    BuildContext context,
    CampusPlace? place,
    bool directions, [
    RouteSession? walk,
  ]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final configured = await googleConfigured();
    if (!context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/campus-map'),
        builder: (_) => CampusMapPage(
          googleConfigured: configured,
          campus: place?.campus ?? campus,
          initialPlace: place,
          showDirections: directions,
          initialWalk: walk,
          location: location,
        ),
      ),
    );
  }
}
