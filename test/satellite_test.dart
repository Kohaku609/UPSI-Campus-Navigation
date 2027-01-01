import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:upsi_campus_navigation/features/map/open_campus_layer.dart';
import 'package:upsi_campus_navigation/features/map/campus_geometry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upsi_campus_navigation/core/app_theme.dart';
import 'package:upsi_campus_navigation/core/campus.dart';
import 'package:upsi_campus_navigation/data/campus_locations.dart';
import 'package:upsi_campus_navigation/features/map/map_controls.dart';
import 'package:upsi_campus_navigation/features/map/map_points.dart';
import 'package:upsi_campus_navigation/features/map/satellite_detail_layer.dart';
import 'package:upsi_campus_navigation/features/map/campus_map_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final first = CampusGeometry.load();
    expect(CampusGeometry.load(), same(first));
    await first;
  });

  test(
    'The shared map retains both campuses and the connecting road',
    () async {
      final geometry = await CampusGeometry.load();
      expect(geometry.features('building', Campus.ksas), hasLength(51));
      expect(geometry.features('building', Campus.ksajs), hasLength(349));
      expect(
        geometry.features('street', Campus.ksas).length,
        greaterThanOrEqualTo(429),
      );
      expect(
        geometry.features('street', Campus.ksajs).length,
        greaterThanOrEqualTo(554),
      );
      expect(geometry.features('street'), hasLength(1411));
      for (final kind in ['green', 'river', 'path', 'water']) {
        expect(geometry.features(kind), isNotEmpty);
      }
    },
  );

  test(
    'Satellite keeps every destination but only labels unambiguous pins',
    () {
      for (final campus in Campus.values) {
        final places = locationsFor(campus);
        for (final zoom in [13.0, 16.0, 18.0, 20.0]) {
          final groups = visiblePins(campus, zoom, null);
          expect(groups.values.expand((g) => g), unorderedEquals(places));
          final labels = spacedPinLabels(groups, zoom, null);
          for (final point in labels) {
            expect(groups[point], hasLength(1));
            expect(groups[point]!.single.approximate, isFalse);
          }
        }
      }
    },
  );

  for (final campus in Campus.values) {
    testWidgets('Local satellite survives a drag and zoom at ${campus.code}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 820);
      addTearDown(tester.view.reset);
      final controller = MapController();
      addTearDown(controller.dispose);
      final place = locationsFor(campus).first;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpenCampusLayer(
              campus: campus,
              controller: controller,
              satellite: true,
              selected: place,
              initialCenter: place.point,
              initialZoom: 18,
              position: place.point,
              onPin: (_) {},
              onBackgroundTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final layer = find.byType(OverlayImageLayer);
      final original = tester.element(layer);
      void verifyLocalPhoto() {
        expect(tester.element(layer), same(original));
        expect(find.byType(TileLayer), findsNothing);
        expect(find.byType(SatelliteDetailLayer), findsOneWidget);
        expect(find.textContaining('Sep–Dec 2026'), findsOneWidget);
        expect(find.byType(MarkerLayer), findsNWidgets(2));
      }

      verifyLocalPhoto();
      final touch = await tester.startGesture(const Offset(100, 300));
      for (int i = 0; i < 5; i++) {
        await touch.moveBy(const Offset(12, 8));
        await tester.pump(const Duration(milliseconds: 40));
        verifyLocalPhoto();
      }
      await touch.up();
      await tester.pumpAndSettle();
      expect(controller.camera.center, isNot(place.point));
      controller.move(place.point, 19);
      controller.rotate(45);
      await tester.pumpAndSettle();
      verifyLocalPhoto();
    });

    testWidgets(
      'Satellite 2026 shows tappable pins offline in ${campus.code}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 640);
        addTearDown(tester.view.reset);
        final controller = MapController();
        addTearDown(controller.dispose);
        final place = locationsFor(
          campus,
        ).firstWhere((p) => p.id == (campus == Campus.ksas ? 'PKU' : 'FKMT'));
        var tapped = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OpenCampusLayer(
                campus: campus,
                controller: controller,
                satellite: true,
                selected: place,
                initialCenter: place.point,
                initialZoom: 16.5,
                position: null,
                onPin: (places) => tapped = places.contains(place),
                onBackgroundTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OverlayImageLayer), findsOneWidget);
        expect(find.byType(TileLayer), findsNothing);
        expect(find.textContaining('Sep–Dec 2026'), findsOneWidget);
        expect(find.byType(SatelliteDetailLayer), findsOneWidget);
        final layer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
        final geometry = tester.widget<SatelliteDetailLayer>(
          find.byType(SatelliteDetailLayer),
        );
        controller.move(place.point, 16.5, offset: const Offset(12, 15));
        await tester.pumpAndSettle();
        expect(
          tester.widget<MarkerLayer>(find.byType(MarkerLayer)),
          same(layer),
        );
        expect(
          tester.widget<SatelliteDetailLayer>(
            find.byType(SatelliteDetailLayer),
          ),
          same(geometry),
        );
        controller.move(place.point, 14);
        await tester.pumpAndSettle();
        expect(find.byType(SatelliteDetailLayer), findsNothing);
        controller.move(place.point, 19);
        await tester.pumpAndSettle();
        expect(find.byType(SatelliteDetailLayer), findsOneWidget);
        expect(find.text(place.id), findsOneWidget);
        await tester.pumpAndSettle();
        final pin = find.bySemanticsLabel(RegExp(RegExp.escape(place.name)));
        await tester.tap(pin.first);
        await tester.pump();
        expect(tapped, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Map, satellite and zoom actions stay separate on a small screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final actions = <Object>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: MapControls(
              satellite: false,
              locating: false,
              onSearch: () {},
              onLocate: () {},
              onCampus: () {},
              onLayer: actions.add,
              onZoom: actions.add,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Satellite'));
      expect(find.byIcon(Icons.hd_outlined), findsNothing);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.tap(find.text('Map'));
      expect(actions, [true, 1.0, -1.0, false]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Changing the map layer keeps the zoom, pin and directions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 820);
    addTearDown(tester.view.reset);
    final place = locationsFor(Campus.ksas).firstWhere((p) => p.id == 'PKU');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CampusMapPage(googleConfigured: false, initialPlace: place),
      ),
    );
    await tester.tap(find.text('Satellite'));
    await tester.pumpAndSettle();
    final controller = tester
        .widget<OpenCampusLayer>(find.byType(OpenCampusLayer))
        .controller;
    expect(controller.camera.zoom, 18);
    expect(controller.camera.center, place.point);
    expect(find.byType(TileLayer), findsNothing);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(controller.camera.zoom, 19);
    expect(find.text('PKU'), findsOneWidget);
    await tester.tap(find.text('Directions'));
    await tester.pumpAndSettle();
    expect(find.text('Plan your route'), findsOneWidget);
    expect(find.textContaining('To University Health Centre'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
