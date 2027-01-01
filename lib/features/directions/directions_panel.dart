import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/campus_place.dart';
import '../../core/place_badge.dart';
import '../nearby/location_service.dart';
import 'direction_sheets.dart';
import 'route_session.dart';
import 'travel_mode.dart';

/// Route to Destination, Rajah 3.4. The map stays interactive above the card.
class DirectionsPanel extends StatelessWidget {
  const DirectionsPanel({
    super.key,
    required this.session,
    required this.destination,
    required this.onPrimary,
    required this.onCancel,
    required this.onSteps,
    required this.onChangeStart,
    required this.onSimulation,
  });

  final RouteSession session;
  final CampusPlace destination;
  final VoidCallback onPrimary, onCancel, onSteps, onChangeStart, onSimulation;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final compact = MediaQuery.sizeOf(context).height < 520;
    final next = s.next;
    final preview = s.manual;
    final demo = s.simulation;
    final canSimulate = preview && !s.started;
    final driving = s.driving;
    final String label;
    if (!s.started) {
      label = preview ? 'Start preview' : 'Start';
    } else if (s.finished) {
      label = 'Done';
    } else {
      label = preview ? 'Next step' : 'Recenter';
    }
    final hint = s.finished
        ? (s.live
              ? (driving
                    ? 'Near the destination access road'
                    : 'You are near the destination pin')
              : (demo != null ? 'End of simulation' : 'End of preview'))
        : s.offRoute
        ? (s.network != null
              ? 'Off route · return to a mapped path'
              : s.recalculating
              ? 'Updating route…'
              : 'Off route · waiting to reconnect')
        : s.instruction.text;
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            compact ? 4 : 12,
            16,
            compact ? 4 : 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (destination.collegeAccess || s.route.mixed)
                Text(
                  destination.source == PinSource.complex &&
                          destination.collegeAccess
                      ? 'College pin · Check block signs · Authorised access only'
                      : 'KAB / KZ · Authorised access only',
                  style: AppTheme.supporting,
                ),
              if (!compact)
                Row(
                  children: [
                    PlaceBadge(destination.category, icon: destination.icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            destination.approximate
                                ? destination.source.label.toUpperCase()
                                : 'DESTINATION',
                            style: const TextStyle(
                              color: AppTheme.green,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                          ),
                          Text(
                            destination.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.heading,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              if (s.requestedMode == TravelMode.motorcycle)
                const Text(
                  'General road route · Check motorcycle access',
                  style: AppTheme.supporting,
                ),
              Row(
                children: [
                  Icon(s.mode.icon, color: AppTheme.blue, size: 19),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${distanceLabel(s.remaining)}  ·  ${s.route.durationLabel(s.remaining)} ${s.route.mixed && !s.started ? s.route.modeLabel : s.mode.action.toLowerCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onSteps,
                    icon: const Icon(
                      Icons.format_list_numbered_rounded,
                      size: 17,
                    ),
                    label: const Text('Steps'),
                  ),
                ],
              ),
              if (!compact)
                Material(
                  color: s.started ? AppTheme.mint : AppTheme.ice,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: s.started ? onSteps : onChangeStart,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            s.started
                                ? actionIcon(s.instruction.action)
                                : (s.live
                                      ? Icons.my_location
                                      : Icons.trip_origin),
                            color: s.started ? AppTheme.green : AppTheme.blue,
                            size: 23,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.started
                                      ? hint
                                      : 'From ${s.startName ?? "my location"}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.ink,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (!s.started && driving)
                                  const Text(
                                    'Estimated time · No live traffic',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                if (s.started && next != null && !s.offRoute)
                                  Text(
                                    'In ${distanceLabel((next.offset - s.progress).clamp(0.0, double.infinity))} · ${next.text}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.supporting.copyWith(
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (!s.started)
                            const Icon(
                              Icons.edit_outlined,
                              size: 17,
                              color: AppTheme.blue,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (!compact) const SizedBox(height: 12),
              Row(
                children: [
                  if (demo != null && !s.finished)
                    IconButton.filledTonal(
                      tooltip: demo.paused
                          ? 'Resume simulation'
                          : 'Pause simulation',
                      onPressed: onSimulation,
                      icon: Icon(
                        demo.paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                      ),
                    ),
                  if (demo != null && !s.finished) const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: FilledButton(
                      onPressed: onPrimary,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (canSimulate) ...[
                    Expanded(
                      flex: 3,
                      child: FilledButton.tonal(
                        onPressed: onSimulation,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          foregroundColor: const Color(0xFF5D299C),
                          backgroundColor: const Color(0xFFEFE7FF),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        child: const Text(
                          'Simulate trip',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cancel',
                      onPressed: onCancel,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ] else
                    Expanded(
                      flex: 2,
                      child: TextButton(
                        onPressed: onCancel,
                        style: TextButton.styleFrom(
                          backgroundColor: AppTheme.field,
                          foregroundColor: AppTheme.ink,
                          minimumSize: const Size(0, 46),
                        ),
                        child: Text(s.started ? 'End' : 'Cancel'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DirectionsHeader extends StatelessWidget {
  const DirectionsHeader({
    super.key,
    required this.session,
    required this.onBack,
    required this.onOverview,
    this.weakSignal = false,
    required this.onLayer,
    required this.satellite,
  });
  final RouteSession session;
  final bool satellite;
  final bool weakSignal;
  final VoidCallback onBack, onOverview, onLayer;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 520;
    final demo = session.simulation;
    final label = demo != null
        ? (session.finished
              ? 'Simulation ended'
              : demo.paused
              ? 'Simulation paused'
              : 'Simulation · ${session.mode.action}')
        : weakSignal && session.live
        ? 'Waiting for accurate GPS'
        : session.offRoute
        ? 'Off route'
        : !session.started
        ? session.route.mixed
              ? session.route.modeLabel
              : session.route.mode == TravelMode.bicycle
              ? 'Bicycle route'
              : session.route.mode == TravelMode.motorcycle
              ? 'Motorcycle route'
              : session.route.online
              ? '${session.route.mode.action} to UPSI'
              : (session.driving
                    ? 'Inter-campus drive'
                    : 'Route to Destination')
        : session.live
        ? (session.mode == TravelMode.bicycle
              ? 'Cycling navigation'
              : session.mode == TravelMode.motorcycle
              ? 'Motorcycle navigation'
              : session.driving
              ? 'Driving navigation'
              : 'Walking navigation')
        : 'Preview · ${session.index + 1}/${session.route.steps.length}';
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, compact ? 2 : 10, 12, 0),
          child: Material(
            color: Colors.white,
            elevation: 4,
            shadowColor: Colors.black26,
            borderRadius: BorderRadius.circular(16),
            child: Row(
              children: [
                BackButton(onPressed: onBack),
                Expanded(
                  child: Text(
                    compact &&
                            session.started &&
                            demo == null &&
                            !weakSignal &&
                            !session.offRoute
                        ? session.instruction.text
                        : label,
                    style: AppTheme.heading.copyWith(fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: satellite ? 'Map' : 'Satellite',
                  onPressed: onLayer,
                  icon: Icon(
                    satellite
                        ? Icons.map_outlined
                        : Icons.satellite_alt_rounded,
                    size: 21,
                  ),
                ),
                IconButton(
                  tooltip: 'Route overview',
                  onPressed: onOverview,
                  icon: const Icon(
                    Icons.zoom_out_map_rounded,
                    color: AppTheme.blue,
                    size: 21,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
