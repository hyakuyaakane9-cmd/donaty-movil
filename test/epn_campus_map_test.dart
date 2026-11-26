import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:donaty_movil/core/widgets/donation_location_map.dart';
import 'package:donaty_movil/core/widgets/epn_geofence_map.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/epn_campus_map.dart';

void main() {
  test('campus map preserves the numbers shown in the official plan', () {
    expect(epnCampusBuildings, hasLength(31));
    expect(
      epnCampusBuildings.map((facility) => facility.number).toSet(),
      hasLength(31),
    );
    expect(
      epnCampusBuildings.map((facility) => facility.number),
      orderedEquals(List<int>.generate(31, (index) => index + 1)),
    );
  });

  test(
    'only outlined building footprints are enabled for collection points',
    () {
      final enabled = epnCampusBuildings
          .where((facility) => facility.configuredForCollection)
          .toList();

      expect(enabled, hasLength(26));
      for (final building in enabled) {
        expect(building.type, EpnCampusFacilityType.building);
        expect(building.outlines, isNotEmpty, reason: building.label);
        for (final outline in building.outlines) {
          expect(
            outline.length,
            greaterThanOrEqualTo(5),
            reason: building.label,
          );
          for (final point in outline) {
            expect(point.dx, inInclusiveRange(0, 1), reason: building.label);
            expect(point.dy, inInclusiveRange(0, 1), reason: building.label);
          }
        }
      }

      expect(
        epnCampusBuildings
            .where((facility) => facility.number >= 28)
            .every((facility) => !facility.configuredForCollection),
        isTrue,
      );
      expect(epnCampusBuildings[6].outlines, isEmpty);
      expect(epnCampusBuildings[6].configuredForCollection, isFalse);
    },
  );

  test(
    'tap hit testing uses the same normalized polygons that are painted',
    () {
      for (final building in epnCampusBuildings.where(
        (facility) => facility.configuredForCollection,
      )) {
        expect(
          building.contains(building.markerPosition),
          isTrue,
          reason: '${building.label} marker is outside its outline',
        );
        expect(
          epnFacilityAt(building.markerPosition)?.number,
          building.number,
          reason: '${building.label} overlaps another selectable footprint',
        );
      }
    },
  );

  test(
    'configured building polygons do not overlap at sampled map positions',
    () {
      final enabled = epnCampusBuildings
          .where((facility) => facility.configuredForCollection)
          .toList();
      for (var y = .005; y < 1; y += .01) {
        for (var x = .005; x < 1; x += .01) {
          final point = Offset(x, y);
          final matches = enabled.where((building) => building.contains(point));
          expect(
            matches.length,
            lessThanOrEqualTo(1),
            reason: 'Overlap at $point: ${matches.map((item) => item.number)}',
          );
        }
      }
    },
  );

  test('sports and unconfigured spaces cannot be selected as buildings', () {
    expect(epnBuildingAt(const Offset(.55, .8)), isNull);
    expect(epnBuildingAt(const Offset(.01, .01)), isNull);
    expect(epnCampusBuildings[27].type, EpnCampusFacilityType.sports);
    expect(epnCampusBuildings[30].type, EpnCampusFacilityType.other);
  });

  test('sample building interiors resolve to their matching identifiers', () {
    expect(epnBuildingAt(const Offset(.56, .39))?.number, 16);
    expect(epnBuildingAt(const Offset(.58, .44))?.number, 17);
  });

  test('the original EPN campus plan is bundled as a Flutter asset', () async {
    final image = await rootBundle.load('assets/images/mapa_epn.jpg');

    expect(image.lengthInBytes, greaterThan(0));
  });

  test('building labels resolve to the existing building geometry', () {
    expect(
      epnBuildingForLabel(
        '16 - Facultad de Ingeniería Eléctrica y Electrónica',
      )?.number,
      16,
    );
    expect(epnBuildingForLabel('Edificio sin número'), isNull);
  });

  testWidgets('the read-only campus plan uses the bundled image, not OSM', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpnCampusMap(
            selectedBuilding: epnBuildingForLabel('16'),
            points: const [],
            onFacilityTapped: (_) {},
            readOnly: true,
            highlightOnlySelected: true,
          ),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<AssetImage>());
    expect((image.image as AssetImage).assetName, 'assets/images/mapa_epn.jpg');
    expect(find.byType(FlutterMap), findsNothing);
  });

  testWidgets(
    'donation pickup location shows the EPN plan with the selected building',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DonationLocationMap(
              address: 'SIMULACIÓN (no GPS real) · 16 - Facultad de Ingeniería',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final campusMap = tester.widget<EpnCampusMap>(find.byType(EpnCampusMap));
      expect(campusMap.selectedBuilding?.number, 16);
      expect(find.byType(FlutterMap), findsNothing);
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        'assets/images/mapa_epn.jpg',
      );
    },
  );

  testWidgets('admin pickup location uses the API-selected EPN building', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DonationLocationMap(
            address: 'Campus principal',
            buildingId: 16,
            buildingName: 'Facultad de Ingeniería Eléctrica y Electrónica',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final campusMap = tester.widget<EpnCampusMap>(find.byType(EpnCampusMap));
    expect(campusMap.selectedBuilding?.number, 16);
    expect(find.byType(FlutterMap), findsNothing);
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/images/mapa_epn.jpg');
  });

  testWidgets(
    'admin pickup location never geocodes addresses outside the EPN plan',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DonationLocationMap(address: 'Calle de ejemplo, México'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final campusMap = tester.widget<EpnCampusMap>(find.byType(EpnCampusMap));
      expect(campusMap.selectedBuilding, isNull);
      expect(find.byType(FlutterMap), findsNothing);
      expect(find.text('Calle de ejemplo, México'), findsOneWidget);
      expect(find.textContaining('No se recibió el edificio'), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        'assets/images/mapa_epn.jpg',
      );
    },
  );

  testWidgets('the static EPN plan can zoom in and out', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpnCampusMap(
            selectedBuilding: epnBuildingForLabel('16'),
            points: const [],
            onFacilityTapped: (_) {},
            readOnly: true,
            highlightOnlySelected: true,
          ),
        ),
      ),
    );

    double scale() => tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!
        .value
        .getMaxScaleOnAxis();

    final initialScale = scale();
    await tester.tap(find.byTooltip('Acercar'));
    await tester.pump();
    final enlargedScale = scale();
    expect(enlargedScale, greaterThan(initialScale));

    await tester.tap(find.byTooltip('Alejar'));
    await tester.pump();
    expect(scale(), lessThan(enlargedScale));
  });

  testWidgets(
    'the GPS map marks only the supplied coordinate and is interactive',
    (tester) async {
      const location = LatLng(-0.2111387, -78.4923210);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EpnGeofenceMap(location: location, interactive: true),
          ),
        ),
      );

      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
      expect(map.options.initialCenter, location);
      expect(map.options.interactionOptions.flags, InteractiveFlag.all);
      expect(markerLayer.markers, hasLength(1));
      expect(markerLayer.markers.single.point, location);
    },
  );

  testWidgets(
    'the GPS map distinguishes simulated, real and assigned-point markers',
    (tester) async {
      const simulated = LatLng(-0.210145, -78.488712);
      const real = LatLng(-0.211, -78.489);
      const pickup = LatLng(-0.209, -78.487);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EpnGeofenceMap(
              location: simulated,
              markerLabel: 'Ubicación simulada (no es GPS real)',
              locationIsSimulated: true,
              realLocation: real,
              pickupLocation: pickup,
            ),
          ),
        ),
      );

      final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
      expect(markerLayer.markers.map((marker) => marker.point), [
        simulated,
        real,
        pickup,
      ]);

      final markerColors = markerLayer.markers.map((marker) {
        final tooltip = marker.child as Tooltip;
        return (tooltip.child as Icon).color;
      });
      expect(markerColors, [
        const Color(0xFF7B1FA2),
        const Color(0xFF008A62),
        const Color(0xFF1565C0),
      ]);
    },
  );

  testWidgets(
    'changing the simulated coordinate moves only its own map marker',
    (tester) async {
      const real = LatLng(-0.211, -78.489);
      const pickup = LatLng(-0.209, -78.487);
      var simulated = const LatLng(-0.210145, -78.488712);

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: Column(
                children: [
                  EpnGeofenceMap(
                    location: simulated,
                    markerLabel: 'Ubicación simulada (no es GPS real)',
                    locationIsSimulated: true,
                    realLocation: real,
                    pickupLocation: pickup,
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () => simulated = const LatLng(-0.2105, -78.4895),
                    ),
                    child: const Text('Mover simulación'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      Future<List<LatLng>> markerPoints() async {
        await tester.pump();
        return tester
            .widget<MarkerLayer>(find.byType(MarkerLayer))
            .markers
            .map((marker) => marker.point)
            .toList();
      }

      expect(await markerPoints(), [simulated, real, pickup]);
      await tester.tap(find.text('Mover simulación'));
      simulated = const LatLng(-0.2105, -78.4895);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 950));
      expect(await markerPoints(), [simulated, real, pickup]);
    },
  );
}
