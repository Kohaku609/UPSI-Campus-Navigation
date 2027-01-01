import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:latlong2/latlong.dart';

import '../../core/campus_place.dart';
import '../../core/meta_footer.dart';
import '../../core/campus.dart';
import '../directions/direction_sheets.dart';
import '../directions/directions_panel.dart';
import '../directions/route_network.dart';
import '../directions/route_session.dart';
import '../directions/travel_mode.dart';
import '../directions/travel_heading.dart';
import '../locations/location_details_page.dart';
import '../nearby/location_service.dart';
import '../search/search_sheet.dart';
import 'campus_map.dart';
import 'follow_camera.dart';
import 'google_campus_layer.dart';
import 'map_controls.dart';
import 'map_credits.dart';
import 'map_place_card.dart';
import 'map_points.dart';
import 'open_campus_layer.dart';
import 'pin_picker.dart';

/// Rajah 3.3 — Campus Map. Kedua-dua lapisan berkongsi carian, GPS dan pin.
class CampusMapPage extends StatefulWidget {
  const CampusMapPage({
    super.key,
    required this.googleConfigured,
    this.campus = Campus.ksajs,
    this.initialPlace,
    this.showDirections = false,
    this.initialWalk,
    this.location = const LocationService(),
  });

  final Campus campus;
  final bool googleConfigured;
  final CampusPlace? initialPlace;
  final bool showDirections;
  final RouteSession? initialWalk;
  final LocationService location;

  @override
  State<CampusMapPage> createState() => _CampusMapPageState();
}

class _CampusMapPageState extends State<CampusMapPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _openMap = MapController();
  google.GoogleMapController? _google;
  late CampusPlace? _selected = widget.initialPlace;
  LatLng? _position;
  bool _satellite = false;
  bool _offline = false;
  bool _locating = false;
  int _locationRequest = 0;

  void _cancelPendingLocation() {
    _locationRequest++;
    _locating = false;
  }

  bool _showUser = false;
  bool _emulator = false;
  StreamSubscription<LocationFix>? _updates;
  final _heading = TravelHeading();
  late final FollowCamera _motion;
  Timer? _signalTimer;
  bool _weakSignal = false;

  // A silent GPS stream must not leave the last position looking current.
  void _armSignalTimeout() {
    _signalTimer?.cancel();
    final age = _fixAt == null
        ? Duration.zero
        : DateTime.now().difference(_fixAt!);
    _signalTimer = Timer(LocationFix.maxAge - age, () {
      if (mounted && _position != null && !_weakSignal) {
        setState(() => _weakSignal = true);
      }
    });
  }

  DateTime? _fixAt;
  double? _accuracy;
  bool _followUser = false;
  Timer? _simulationTimer;
  Offset? _pointerStart;
  final _viewport = GlobalKey();
  RouteSession? _walk;
  bool _planning = false;
  bool _trackingBeforeWalk = false;

  @override
  void initState() {
    super.initState();
    _motion = FollowCamera(_openMap, this);
    WidgetsBinding.instance.addObserver(this);
    if (widget.showDirections) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _directions(widget.initialWalk);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _signalTimer?.cancel();
    _updates?.cancel();
    _simulationTimer?.cancel();
    _motion.dispose();
    _openMap.dispose();
    // GoogleMap mengurus pelupusan pengawalnya sendiri.
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _suspendTracking();
      _motion.stop();
      _simulationTimer?.cancel();
      _simulationTimer = null;
    } else if (state == AppLifecycleState.resumed) {
      if (_walk?.simulation != null) {
        _runSimulation();
      } else if (_position != null && !_locating && (_walk?.live ?? true)) {
        _heading.reset();
        _watchLocation();
      }
    }
  }

  late Campus _campus = widget.initialPlace?.campus ?? widget.campus;
  static final _campusBounds = {
    for (final c in Campus.values)
      c: LatLngBounds.fromPoints(pinsFor(c).keys.toList()),
  };
  LatLngBounds get _bounds => _campusBounds[_campus]!;
  LatLng get campusCenter => _bounds.center;

  double get _campusZoom {
    final size = MediaQuery.sizeOf(context);
    final span = math.max(
      (_bounds.east - _bounds.west) / math.max(100, size.width - 100),
      (_bounds.north - _bounds.south) / math.max(100, size.height - 440),
    );
    return (math.log(360 / (256 * span)) / math.ln2).clamp(12.0, 17.0);
  }

  void _move(
    LatLng target,
    double zoom, {
    double bearing = 0,
    bool smooth = false,
  }) {
    if (widget.googleConfigured) {
      _google?.animateCamera(
        google.CameraUpdate.newCameraPosition(
          google.CameraPosition(
            target: googlePoint(target),
            zoom: zoom,
            bearing: bearing,
          ),
        ),
      );
    } else {
      _motion.move(target, zoom, bearing, smooth: smooth);
    }
  }

  void _follow(RouteSession walk, {bool smooth = false}) {
    final demo = walk.simulation;
    final point = demo?.point ?? _position;
    if (point == null || !walk.follow || (walk.live && _weakSignal)) return;
    _move(
      point,
      walk.driving ? 16.5 : 18,
      bearing: demo?.bearing ?? _heading.degrees ?? 0,
      smooth: smooth,
    );
  }

  void _onDrag(PointerMoveEvent event) {
    final start = _pointerStart;
    if (start == null || (event.position - start).distance < 8) return;
    _pointerStart = null;
    if (_locating) setState(_cancelPendingLocation);
    _motion.stop();
    _followUser = false;
    _walk?.follow = false;
  }

  void _zoom(double delta) {
    if (_locating) setState(_cancelPendingLocation);
    _motion.stop();
    _followUser = false;
    if (widget.googleConfigured) {
      _google?.animateCamera(google.CameraUpdate.zoomBy(delta));
    } else {
      final camera = _openMap.camera;
      _openMap.move(camera.center, (camera.zoom + delta).clamp(3.0, 20.0));
    }
  }

  void _changeLayer(bool satellite) {
    if (_satellite == satellite) return;
    setState(() {
      _satellite = satellite;
    });
  }

  Future<void> _directions([RouteSession? estimate]) async {
    final destination = _selected;
    if (destination == null || _planning) return;
    final previous = _walk;
    setState(() {
      _cancelPendingLocation();
      _planning = true;
    });
    try {
      final walk =
          estimate ??
          await planRoute(
            context,
            destination,
            widget.location,
            initialMode: previous?.requestedMode ?? TravelMode.automatic,
          );
      if (!mounted ||
          walk == null ||
          _walk != previous ||
          _selected != destination) {
        return;
      }
      if (_walk == null) _trackingBeforeWalk = _position != null;
      _followUser = false;
      if (!walk.live) {
        _suspendTracking();
        if (!_trackingBeforeWalk) _position = null;
      }
      _weakSignal = false;
      _heading.reset(walk.live ? walk.route.origin : null);
      setState(() {
        _walk = walk;
        if (walk.route.online) _offline = false;
        if (walk.live) {
          // A fix received while the provider was calculating may be newer
          // than the origin. Never assign the response time to an old fix.
          final originAt = walk.originAt ?? DateTime.now();
          if (_position == null ||
              _fixAt == null ||
              !_fixAt!.isAfter(originAt)) {
            _position = walk.route.origin;
            _accuracy = null;
            _fixAt = originAt;
          }
          _weakSignal = LocationFix.expired(_fixAt, DateTime.now());
        }
      });
      if (walk.live) {
        _watchLocation();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _walk == walk) _overview();
      });
    } finally {
      if (mounted) setState(() => _planning = false);
    }
  }

  void _suspendTracking() {
    _signalTimer?.cancel();
    _updates?.cancel();
    _updates = null;
  }

  void _cancelWalk() {
    if (_walk == null) return;
    _simulationTimer?.cancel();
    _simulationTimer = null;
    if (!_trackingBeforeWalk) {
      _suspendTracking();
      _heading.reset();
      _position = null;
    } else if (_position != null) {
      if (_updates == null) _weakSignal = true;
      _watchLocation();
    }
    setState(() => _walk = null);
    _select(_selected);
  }

  void _overview() {
    final walk = _walk;
    final box = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (walk == null || box == null) return;
    walk.follow = false;
    final bounds = LatLngBounds.fromPoints(walk.route.bounds);
    // Allow space above the path for the title and the destination marker.
    final w = math.max(90.0, box.size.width - 90);
    final h = math.max(
      60.0,
      box.size.height - 195 - MediaQuery.paddingOf(context).top,
    );
    final span = math.max(
      (bounds.east - bounds.west) / w,
      (bounds.north - bounds.south) / h,
    );
    final zoom = (math.log(360 / (256 * span)) / math.ln2).clamp(3.0, 18.5);
    final shift =
        math.min(50.0, box.size.height * 0.11) *
        360 /
        (256 * math.pow(2, zoom));
    _move(
      LatLng(bounds.center.latitude + shift, bounds.center.longitude),
      zoom,
    );
  }

  void _simulation() {
    final walk = _walk!;
    if (walk.simulation == null) {
      setState(walk.beginSimulation);
      _follow(walk);
    } else {
      final demo = walk.simulation!;
      setState(() => demo.paused = !demo.paused);
    }
    _runSimulation();
  }

  void _runSimulation() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    final walk = _walk;
    if (walk == null || walk.finished || walk.simulation?.paused != false) {
      return;
    }
    _simulationTimer = Timer.periodic(const Duration(milliseconds: 500), (
      timer,
    ) {
      setState(walk.advanceSimulation);
      _follow(walk, smooth: true);
      if (walk.finished) timer.cancel();
    });
  }

  void _advance() {
    final walk = _walk!;
    if (walk.finished) {
      _cancelWalk();
      return;
    }
    final starting = !walk.started;
    if (starting) {
      walk.begin();
    } else if (walk.manual) {
      walk.previewStep(walk.index + 1);
    }
    setState(() => walk.follow = true);
    if (walk.manual) {
      _move(walk.instruction.start, walk.driving ? 16.5 : 18);
    } else if (starting && walk.live && _position != null && !_weakSignal) {
      _updateRoute(walk, _position!, smooth: false);
    } else {
      _follow(walk);
    }
  }

  Future<void> _steps() async {
    final walk = _walk!;
    final route = walk.route;
    final step = await showRouteSteps(context, walk);
    if (!mounted || step == null || walk != _walk || walk.route != route) {
      return;
    }
    setState(() {
      walk.follow = false;
      if (walk.manual) walk.previewStep(step);
    });
    _move(
      route.steps[step].start,
      route.drivingAt(route.steps[step].offset) ? 16.5 : 18,
    );
  }

  void _newFix(LocationFix fix) {
    final walk = _walk;
    if (walk != null && !walk.live) return;
    // Do not reroute or announce arrival on an imprecise network location.
    if (fix.time != null && _fixAt != null && fix.time!.isBefore(_fixAt!)) {
      return;
    }
    if (!fix.usable(DateTime.now(), limit: walk?.driving == true ? 35 : 20)) {
      if (!_weakSignal) setState(() => _weakSignal = true);
      return;
    }
    final point = LatLng(fix.coordinates.latitude, fix.coordinates.longitude);
    setState(() {
      if (walk == null && _followUser) {
        _campus = campusAt(point) ?? _campus;
      }
      _fixAt = fix.time ?? DateTime.now();
      _armSignalTimeout();
      _accuracy = fix.accuracy;
      _position = point;
      _weakSignal = false;
      _heading.add(point, course: fix.course, accuracy: fix.accuracy);
    });
    if (walk == null) {
      if (_followUser) {
        _move(point, 17.5, bearing: _heading.degrees ?? 0, smooth: true);
      }
      return;
    }
    if (walk.started && !walk.finished) _updateRoute(walk, point, smooth: true);
  }

  void _updateRoute(RouteSession walk, LatLng point, {required bool smooth}) {
    try {
      final changed = walk.update(point);
      if (walk.offRoute && walk.network == null && !walk.recalculating) {
        unawaited(_refreshDrive(walk, point));
      }
      if (changed) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Route updated')));
      }
      _follow(walk, smooth: smooth);
    } on RouteProblem catch (error) {
      _cancelWalk();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _refreshDrive(RouteSession walk, LatLng point) async {
    try {
      final changed = await walk.refresh(point);
      if (!mounted || _walk != walk || !changed) return;
      final latest = _position;
      if (latest != null && !_weakSignal) walk.update(latest);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Route updated')));
    } on RouteProblem catch (error) {
      if (!mounted || _walk != walk || !walk.offRoute) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted && _walk == walk) setState(() {});
    }
  }

  void _select(CampusPlace? place) {
    setState(() {
      // An older GPS request may still be waiting for Android permission.
      _cancelPendingLocation();
      _followUser = false;
      if (place != null) _campus = place.campus;
      _selected = place;
      _showUser = false;
    });
    _move(place?.point ?? campusCenter, place == null ? _campusZoom : 18);
  }

  Future<void> _search({bool focus = true}) async {
    final result = await showSearchSheet(
      context,
      CampusMap(campus: _campus),
      focus: focus,
      pickOnMap: true,
    );
    if (mounted && result != null) _select(result);
  }

  Future<void> _onPin(List<CampusPlace> places) async {
    if (_walk != null) {
      _steps();
      return;
    }
    final result = await pickPin(context, places);
    if (mounted && result != null) _select(result);
  }

  void _details() {
    final place = _selected;
    if (place == null) {
      _search(focus: false);
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/location-details'),
        builder: (detailsContext) => LocationDetailsPage(
          place: place,
          location: widget.location,
          fromMap: true,
          origin: _weakSignal ? null : _position,
          originAt: _fixAt,
          onView: () {
            Navigator.pop(detailsContext);
            _select(place);
          },
          onDirections: (walk) {
            Navigator.pop(detailsContext);
            _directions(walk);
          },
        ),
      ),
    );
  }

  Future<void> _locate() async {
    if (_locating || _walk != null) return;
    final request = ++_locationRequest;
    bool current() => mounted && request == _locationRequest;
    setState(() => _locating = true);
    try {
      final emulator = await widget.location.isEmulator();
      if (!current()) return;
      final fix = await widget.location.current();
      if (!current()) return;
      final stamp = fix.time ?? DateTime.now();
      final useTracked =
          _position != null &&
          !_weakSignal &&
          _fixAt != null &&
          _fixAt!.isAfter(stamp);
      final point = useTracked
          ? _position!
          : LatLng(fix.coordinates.latitude, fix.coordinates.longitude);
      setState(() {
        if (!useTracked) {
          _fixAt = stamp;
          _accuracy = fix.accuracy;
        }
        _weakSignal = false;
        _position = point;
        _campus = campusAt(point) ?? _campus;
        _emulator = emulator;
        _heading.reset(point);
        _followUser = true;
        _showUser = true;
        _selected = null;
      });
      _move(point, 17.5);
      _watchLocation();
    } on Exception catch (error) {
      if (!current()) return;
      _locationError(error);
    } finally {
      if (current()) setState(() => _locating = false);
    }
  }

  void _watchLocation() {
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused) {
      return;
    }
    _armSignalTimeout();
    if (_updates != null) return;
    _updates = widget.location.updates().listen(
      (fix) {
        if (mounted) {
          _newFix(fix);
        }
      },
      onError: (Object error) {
        if (mounted) _locationError(error);
      },
      onDone: () {
        _updates = null;
        if (mounted && _position != null) {
          _locationError(LocationProblem.unavailable);
        }
      },
      cancelOnError: true,
    );
  }

  void _locationError(Object error) {
    final wasNavigating = _walk?.live == true;
    if (wasNavigating) _cancelWalk();
    _suspendTracking();
    setState(() {
      _position = null;
      _heading.reset();
      _followUser = false;
      _showUser = false;
    });
    final problem = error is LocationProblem
        ? error
        : LocationProblem.unavailable;
    final needsSettings =
        problem == LocationProblem.disabled ||
        problem == LocationProblem.approximate ||
        problem == LocationProblem.blocked;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(problem.message),
          action: SnackBarAction(
            label: needsSettings ? 'Settings' : 'Try again',
            onPressed: () async {
              if (!mounted) return;
              if (!needsSettings) {
                if (wasNavigating) {
                  _directions();
                } else {
                  _locate();
                }
                return;
              }
              try {
                if (await widget.location.settings(problem)) return;
              } on Exception {
                // Sesetengah peranti tidak menyediakan pintasan ke tetapan.
              }
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Open Location in Android settings.'),
                  ),
                );
              }
            },
          ),
        ),
      );
  }

  String? get _distance {
    final user = _position;
    final place = _selected;
    if (_weakSignal || user == null || place == null) return null;
    return distanceLabel(
      Geolocator.distanceBetween(
        user.latitude,
        user.longitude,
        place.latitude,
        place.longitude,
      ),
    );
  }

  void _clearSelection() {
    if (_walk != null) return;
    setState(() {
      _cancelPendingLocation();
      _selected = null;
      _followUser = false;
      _showUser = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final center = widget.initialPlace?.point ?? campusCenter;
    final zoom = widget.initialPlace == null ? _campusZoom : 18.0;
    final walk = _walk;
    final demo = walk?.simulation;
    final visiblePosition =
        demo?.point ??
        ((walk == null ? !_weakSignal : walk.live) ? _position : null);
    final bearing =
        demo?.bearing ?? (visiblePosition != null ? _heading.degrees : null);
    return PopScope(
      canPop: walk == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && walk != null) _cancelWalk();
      },
      child: Scaffold(
        bottomNavigationBar: const SafeArea(
          top: false,
          child: MetaFooter(compact: true),
        ),
        // The search sheet already handles keyboard insets. Keep its map steady.
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            AbsorbPointer(
              absorbing: _planning,
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      key: _viewport,
                      fit: StackFit.expand,
                      children: [
                        Listener(
                          onPointerDown: (event) =>
                              _pointerStart = event.position,
                          onPointerMove: _onDrag,
                          child: widget.googleConfigured
                              ? GoogleCampusLayer(
                                  campus: _campus,
                                  route: walk?.route,
                                  previewPoint: walk?.previewPoint,
                                  satellite: _satellite,
                                  selected: _selected,
                                  initialCenter: center,
                                  initialZoom: zoom,
                                  position: visiblePosition,
                                  bearing: bearing,
                                  simulated: demo != null,
                                  onCreated: (controller) {
                                    _google = controller;
                                    if (mounted && _walk != null) _overview();
                                  },
                                  onPin: _onPin,
                                  onBackgroundTap: _clearSelection,
                                )
                              : OpenCampusLayer(
                                  motion: _motion,
                                  campus: _campus,
                                  offline:
                                      _offline ||
                                      (demo != null &&
                                          !_satellite &&
                                          !walk!.route.online),
                                  route: walk?.route,
                                  previewPoint: walk?.previewPoint,
                                  previewDriving: walk?.driving ?? false,
                                  controller: _openMap,
                                  satellite: _satellite,
                                  selected: _selected,
                                  initialCenter: center,
                                  initialZoom: zoom,
                                  position: visiblePosition,
                                  bearing: bearing,
                                  simulated: demo != null,
                                  onPin: _onPin,
                                  onBackgroundTap: _clearSelection,
                                ),
                        ),
                        if (widget.googleConfigured && walk != null)
                          const Positioned(
                            right: 6,
                            bottom: 6,
                            child: MapCredits(satellite: false),
                          ),
                        if (walk != null)
                          DirectionsHeader(
                            session: walk,
                            onBack: _cancelWalk,
                            onOverview: _overview,
                            weakSignal: _weakSignal,
                            onLayer: () => _changeLayer(!_satellite),
                            satellite: _satellite,
                          )
                        else
                          MapControls(
                            offline: _offline,
                            onOffline: widget.googleConfigured
                                ? null
                                : () {
                                    setState(() {
                                      _offline = !_offline;
                                      _satellite = false;
                                    });
                                    if (_offline) _select(_selected);
                                  },
                            satellite: _satellite,
                            locating: _locating,
                            onSearch: _search,
                            onLocate: _locate,
                            onCampus: () => _select(null),
                            onLayer: _changeLayer,
                            onZoom: _zoom,
                          ),
                      ],
                    ),
                  ),
                  if (walk != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                      ),
                      child: SingleChildScrollView(
                        child: DirectionsPanel(
                          session: walk,
                          destination: _selected!,
                          onPrimary: _advance,
                          onSimulation: _simulation,
                          onSteps: _steps,
                          onCancel: _cancelWalk,
                          onChangeStart: _directions,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.50,
                      ),
                      child: SingleChildScrollView(
                        child: MapPlaceCard(
                          campus: _campus,
                          place: _selected,
                          showUser: _showUser,
                          accuracy: _accuracy,
                          weakSignal: _weakSignal,
                          emulator: _emulator,
                          outside:
                              _position != null &&
                              !upsiArea.contains(_position!),
                          distance: _distance,
                          onPressed: _details,
                          onDirections: _directions,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_planning && ModalRoute.isCurrentOf(context) == true)
              const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
