import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_theme.dart';
import '../../core/campus_place.dart';
import '../../core/campus_sheet.dart';
import '../map/campus_map.dart';
import '../map/map_points.dart';
import '../nearby/location_service.dart';
import '../search/search_sheet.dart';
import 'route_network.dart';
import 'route_planner.dart';
import 'campus_route.dart';
import 'route_session.dart';

enum StartChoice { gps, campus, settings, klia }

/// Keep the selected destination even if GPS is unavailable or off campus.
Future<RouteSession?> planRoute(
  BuildContext context,
  CampusPlace destination,
  LocationService location,
) async {
  String? warning;
  LocationProblem? settings;
  bool transfer = false;
  while (true) {
    if (!context.mounted) return null;
    final choice = await chooseStart(
      context,
      destination,
      warning: warning,
      settings: settings != null,
      transfer: transfer,
    );
    if (!context.mounted || choice == null) return null;
    if (choice == StartChoice.settings && settings != null) {
      try {
        if (await location.settings(settings)) return null;
      } on Exception {
        // Some Android versions do not expose the settings shortcut.
      }
      warning = 'Open Location in Android settings and try again.';
      continue;
    }
    settings = null;
    LatLng origin;
    CampusPlace? start;
    DateTime? originAt;
    if (choice == StartChoice.klia) {
      origin = const LatLng(2.75548, 101.68105);
    } else if (choice == StartChoice.campus) {
      final place = await showSearchSheet(
        context,
        CampusMap(campus: destination.campus),
        title: 'Starting point',
        pickOnMap: true,
        focus: false,
      );
      if (place == null) continue;
      origin = place.point;
      start = place;
    } else {
      try {
        final fix = await location.current();
        originAt = fix.time ?? DateTime.now();
        origin = LatLng(fix.coordinates.latitude, fix.coordinates.longitude);
      } on Exception catch (error) {
        final problem = error is LocationProblem
            ? error
            : LocationProblem.unavailable;
        if (problem == LocationProblem.disabled ||
            problem == LocationProblem.approximate ||
            problem == LocationProblem.blocked) {
          settings = problem;
        }
        warning = problem.message;
        continue;
      }
    }
    if (!context.mounted) return null;
    try {
      return await routeTo(
        destination: destination,
        origin: origin,
        originAt: originAt,
        start: start,
        previewName: choice == StartChoice.klia ? 'KLIA Terminal 1' : null,
      );
    } on RouteProblem catch (error) {
      transfer = error == RouteProblem.overseas || choice == StartChoice.klia;
      warning = error == RouteProblem.samePin && start != null
          ? 'These stops are within 15 m. Choose another starting point.'
          : error.message;
    }
  }
}

Future<StartChoice?> chooseStart(
  BuildContext context,
  CampusPlace destination, {
  String? warning,
  bool settings = false,
  bool transfer = false,
}) => showCampusSheet<StartChoice>(
  context,
  title: 'Plan your route',
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('To ${destination.name}', style: AppTheme.heading),
      if (destination.collegeAccess)
        Text(destination.accessNotice, style: AppTheme.supporting),
      if (destination.approximate)
        Text(destination.source.label, style: AppTheme.supporting),
      const SizedBox(height: 12),
      if (warning != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            warning,
            style: AppTheme.supporting.copyWith(color: const Color(0xFF994411)),
          ),
        ),
      if (settings)
        TextButton(
          onPressed: () => Navigator.pop(context, StartChoice.settings),
          child: const Text('Open settings'),
        ),
      if (transfer)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.flight_land, color: AppTheme.blue),
          title: const Text('Preview from KLIA Terminal 1'),
          subtitle: const Text('Road segment only · no flight included'),
          onTap: () => Navigator.pop(context, StartChoice.klia),
        ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.my_location_rounded, color: AppTheme.blue),
        title: const Text('My location'),
        subtitle: const Text(
          'Walk on campus or drive from Peninsular Malaysia. Outside the local map, OSRM receives your position and destination to plan or update a route.',
        ),
        onTap: () => Navigator.pop(context, StartChoice.gps),
      ),
      const Divider(),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.place_outlined, color: AppTheme.green),
        title: const Text('Choose a campus start'),
        subtitle: const Text('Preview or simulate a trip without GPS'),
        onTap: () => Navigator.pop(context, StartChoice.campus),
      ),
    ],
  ),
);

IconData actionIcon(RouteAction action) => switch (action) {
  RouteAction.left => Icons.turn_left_rounded,
  RouteAction.right => Icons.turn_right_rounded,
  RouteAction.roundabout => Icons.roundabout_left_rounded,
  RouteAction.join => Icons.directions_walk_rounded,
  RouteAction.straight => Icons.straight_rounded,
  RouteAction.entrance => Icons.meeting_room_outlined,
  RouteAction.arrive => Icons.flag_rounded,
};

Future<int?> showRouteSteps(BuildContext context, RouteSession session) {
  final route = session.route;
  return showCampusSheet<int>(
    context,
    title: route.mixed
        ? route.modeLabel
        : route.driving
        ? 'Driving directions'
        : 'Walking steps',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'From ${session.startName ?? "My location"}',
          style: AppTheme.heading,
        ),
        const SizedBox(height: 8),
        Text(
          route.mixed
              ? 'Drive on the blue route and walk on the green route. Change at the KAB / KZ gate. Authorised entry only. Dotted sections are estimates. Use marked paths and entrances.'
              : route.driving
              ? 'Follow traffic signs and gate restrictions. Dotted sections mark the distance to the road. Continue on foot from the access road. No live traffic.'
              : 'Dotted links estimate the distance between a pin and the mapped road. Use marked paths, crossings and entrances.',
          style: AppTheme.supporting,
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < route.steps.length; i++)
          ListTile(
            selected: i == session.index,
            contentPadding: EdgeInsets.zero,
            leading: Icon(actionIcon(route.steps[i].action)),
            title: Text(route.steps[i].text),
            subtitle: i == route.steps.length - 1
                ? null
                : Text(
                    distanceLabel(
                      route.steps[i + 1].offset - route.steps[i].offset,
                    ),
                  ),
            onTap: () => Navigator.pop(context, i),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
        const Divider(),
        const Text(
          'Road network © OpenStreetMap contributors · ODbL 1.0',
          style: AppTheme.supporting,
        ),
        if (route.online) ...[
          TextButton(
            onPressed: () => launchUrl(
              Uri.parse('https://routing.openstreetmap.de/about.html'),
            ),
            child: const Text('OSRM · FOSSGIS · Route service and privacy'),
          ),
          TextButton(
            onPressed: () =>
                launchUrl(Uri.parse('https://www.openstreetmap.org/fixthemap')),
            child: const Text('Fix the map'),
          ),
        ],
      ],
    ),
  );
}
