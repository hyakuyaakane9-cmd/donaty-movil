import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/core/constants/epn_campus_geofence.dart';
import 'package:donaty_movil/core/constants/donation_endpoints.dart';
import 'package:donaty_movil/features/donation_admin/data/models/donation_admin_models.dart';
import 'package:donaty_movil/features/donations/data/models/donation_model.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/repositories/donation_repository.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donor_donation_detail_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donor_donations_page.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_qr_widget.dart';
import 'package:donaty_movil/features/qr_scan/data/models/scanned_donation_model.dart';
import 'package:donaty_movil/features/qr_scan/presentation/pages/scanned_donation_page.dart';
import 'package:donaty_movil/features/qr_scan/presentation/widgets/scanned_donation_location_section.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';

void main() {
  group('QR donation trace parsing', () {
    testWidgets(
      'flutter_map recognizes two-pointer pinch without a scroll parent',
      (tester) async {
        final controller = MapController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 300,
                child: FlutterMap(
                  mapController: controller,
                  options: const MapOptions(
                    initialCenter: LatLng(-0.211, -78.489),
                    initialZoom: 16,
                    minZoom: 14,
                    maxZoom: 22,
                    interactionOptions: InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),
                  children: const [],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final mapFinder = find.byType(FlutterMap);
        final zoomBefore = controller.camera.zoom;
        final center = tester.getCenter(mapFinder);
        final firstPointer = await tester.createGesture(pointer: 11);
        final secondPointer = await tester.createGesture(pointer: 12);
        await firstPointer.down(
          center + const Offset(-24, 0),
          timeStamp: const Duration(milliseconds: 1),
        );
        await secondPointer.down(
          center + const Offset(24, 0),
          timeStamp: const Duration(milliseconds: 2),
        );
        await firstPointer.moveTo(
          center + const Offset(-36, 0),
          timeStamp: const Duration(milliseconds: 20),
        );
        await secondPointer.moveTo(
          center + const Offset(36, 0),
          timeStamp: const Duration(milliseconds: 30),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await firstPointer.up(timeStamp: const Duration(milliseconds: 40));
        await secondPointer.up(timeStamp: const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(controller.camera.zoom, greaterThan(zoomBefore));
        await tester.pumpWidget(const SizedBox.shrink());
        controller.dispose();
      },
    );

    test(
      'reads trace, collection point and explicitly responsible collector',
      () {
        final donation = ScannedDonationModel.fromJson({
          '_id': 'donation-trace-1',
          'campana': {'_id': 'campaign-trace-1', 'nombre': 'Campaña escolar'},
          'nombreBien': 'Mochila',
          'historial': [
            {
              'estado': 'Entregada',
              'fecha': '2026-10-12T12:00:00Z',
              'observacion': 'Recibida',
            },
            {
              'estado': 'Pendiente',
              'fecha': '2026-10-10T12:00:00Z',
              'responsable': {'nombre': 'Ana', 'apellido': 'Paz'},
            },
          ],
          'puntoRecoleccion': {
            '_id': 'point-1',
            'edificio': 'Edificio A',
            'piso': '1',
            'aula': '101',
          },
          'recolectoresAsignados': [
            {'_id': 'collector-1', 'nombre': 'Luis', 'apellido': 'Vera'},
            {
              '_id': 'collector-2',
              'nombre': 'Marta',
              'apellido': 'Paz',
              'responsable': true,
            },
          ],
          'ubicacionRecolector': {
            'latitude': -0.18,
            'longitude': -78.46,
            'activa': true,
            'updatedAt': '2026-10-12T12:10:00Z',
          },
        });

        expect(donation.title, 'Mochila');
        expect(donation.campanaId, 'campaign-trace-1');
        expect(donation.campanaNombre, 'Campaña escolar');
        expect(donation.edificio, 'Edificio A');
        expect(donation.piso, '1');
        expect(donation.aula, '101');
        expect(donation.recolectorNombre, 'Marta Paz');
        expect(donation.recolectoresRelacionados, hasLength(2));
        expect(donation.historial.map((record) => record.status), [
          'Pendiente',
          'Entregada',
        ]);
        expect(donation.hasCollectorCoordinates, isTrue);
        expect(donation.gpsActivo, isTrue);
      },
    );

    test('orders en entrega before entregada when transition dates tie', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-tied-trace-statuses',
        'historial': [
          {'estado': 'entregada', 'fecha': '2026-10-12T12:00:00Z'},
          {'estado': 'en_entrega', 'fecha': '2026-10-12T12:00:00Z'},
        ],
      });

      expect(donation.historial.map((record) => record.status), [
        'en_entrega',
        'entregada',
      ]);
    });

    test('prefers the actual status event timestamp over its date field', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-status-event-timestamp',
        'historial': [
          {
            'estado': 'en_entrega',
            'fecha': '2026-11-23T12:00:00Z',
            'createdAt': '2026-11-23T12:00:00Z',
          },
          {
            'estado': 'entregada',
            'fecha': '2026-11-22T12:00:00Z',
            'createdAt': '2026-11-23T14:00:00Z',
          },
        ],
      });

      expect(donation.historial.map((record) => record.status), [
        'en_entrega',
        'entregada',
      ]);
      expect(
        donation.historial.last.changedAt?.toUtc(),
        DateTime.parse('2026-11-23T14:00:00Z'),
      );
    });

    test('uses the registered delivery date for the delivered trace event', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-registered-delivery-date',
        'historial': [
          {'estado': 'en_entrega', 'fecha': '2026-11-23T12:00:00Z'},
          {'estado': 'entregada', 'fecha': '2026-11-22T12:00:00Z'},
        ],
        'entrega': {'fechaEntrega': '2026-11-23T14:00:00Z'},
      });

      expect(
        donation.historial.last.changedAt?.toUtc(),
        DateTime.parse('2026-11-23T14:00:00Z'),
      );
    });

    test(
      'orders trace statuses by donation chronology when dates are missing',
      () {
        final donation = ScannedDonationModel.fromJson({
          '_id': 'donation-missing-trace-status-dates',
          'historial': [
            {'estado': 'entregada'},
            {'estado': 'recolectada', 'fecha': '2026-10-12T10:00:00Z'},
            {'estado': 'asignada'},
          ],
          'evidencias': [
            {
              'etapa': 'recepcion',
              'imagenUrl': 'https://images.example/collected.jpg',
              'createdAt': '2026-10-12T10:30:00Z',
            },
          ],
        });

        expect(
          donation.historial
              .where((record) => record.kind == 'status')
              .map((record) => donationStatusFromString(record.status)),
          [
            DonationStatus.assigned,
            DonationStatus.collected,
            DonationStatus.delivered,
          ],
        );
      },
    );

    test(
      'places a dated reassignment before delivery when an earlier state has no date',
      () {
        final donation = ScannedDonationModel.fromJson({
          '_id': 'donation-reassignment-before-delivery',
          'recolectorResponsable': {
            '_id': 'collector-principal',
            'nombre': 'Ana',
            'apellido': 'Principal',
            'responsable': true,
          },
          'historial': [
            {'estado': 'entregada', 'fecha': '2026-10-12T12:00:00Z'},
            {'estado': 'asignada'},
          ],
          'historialRecolectores': [
            {
              'recolectorAnteriorNombre': 'Luis Vera',
              'recolectorNuevoNombre': 'Ana Principal',
              'fecha': '2026-10-12T11:00:00Z',
            },
          ],
        });

        expect(donation.historial.map((record) => record.status), [
          'asignada',
          'Recolector reasignado',
          'entregada',
        ]);
        expect(donation.historial.last.responsible, 'Ana Principal');
      },
    );

    test('places same-time reassignment before the delivered state', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-tied-reassignment-delivery',
        'historial': [
          {'estado': 'entregada', 'fecha': '2026-10-12T12:00:00Z'},
          {'estado': 'asignada', 'fecha': '2026-10-10T12:00:00Z'},
        ],
        'historialRecolectores': [
          {
            'recolectorAnteriorNombre': 'Luis Vera',
            'recolectorNuevoNombre': 'Ana Principal',
            'fecha': '2026-10-12T12:00:00Z',
          },
        ],
      });

      expect(donation.historial.map((record) => record.status), [
        'asignada',
        'Recolector reasignado',
        'entregada',
      ]);
    });

    test('groups collection photos from the same trace event', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-grouped-collection-photos',
        'evidencias': [
          {
            'etapa': 'recepción',
            'imagenUrl': 'https://images.example/collected-front.jpg',
            'createdAt': '2026-10-12T10:30:00Z',
          },
          {
            'etapa': 'recepcion',
            'imagenUrl': 'https://images.example/collected-back.jpg',
            'createdAt': '2026-10-12T10:30:45Z',
          },
        ],
      });

      final collectionEvents = donation.historial
          .where((record) => record.kind == 'evidence')
          .toList();
      expect(collectionEvents, hasLength(1));
      expect(collectionEvents.single.imageUrls, [
        'https://images.example/collected-front.jpg',
        'https://images.example/collected-back.jpg',
      ]);
    });

    test('parses collection evidence, reassignment and delivery details', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-trace-evidence',
        'evidencias': [
          {
            'etapa': 'recepcion',
            'imagenUrl': 'https://images.example/collected.jpg',
            'createdAt': '2026-10-10T10:30:00Z',
          },
        ],
        'historial': [
          {'estado': 'Entregada', 'fecha': '2026-10-12T12:00:00Z'},
          {
            'estado': 'Pendiente de recolección',
            'fecha': '2026-10-10T10:00:00Z',
          },
        ],
        'historialRecolectores': [
          {
            'recolectorAnteriorNombre': 'Ana Paz',
            'recolectorNuevoNombre': 'Luis Vera',
            'fecha': '2026-10-11T12:00:00Z',
          },
        ],
        'entrega': {
          'nombreReceptor': 'María',
          'apellidoReceptor': 'López',
          'cargoReceptor': 'Directora',
          'telefonoReceptor': '0990000000',
          'descripcionBienes': 'Alimentos no perecibles',
          'fechaEntrega': '2026-10-12T12:00:00Z',
        },
      });

      expect(donation.evidencias, hasLength(1));
      expect(donation.evidencias.single.stage, 'recepcion');
      expect(donation.historial.map((record) => record.status), [
        'Pendiente de recolección',
        'Evidencia de recepción',
        'Recolector reasignado',
        'Entregada',
      ]);
      expect(
        donation.historial[2].observation,
        contains('Ana Paz → Luis Vera'),
      );
      expect(donation.historial.first.changedAt, isNotNull);
      expect(donation.receptorNombre, 'María López');
      expect(donation.receptorCargo, 'Directora');
      expect(donation.receptorTelefono, '0990000000');
      expect(donation.descripcionEntrega, 'Alimentos no perecibles');
      expect(
        donation.fechaEntrega?.toUtc(),
        DateTime.parse('2026-10-12T12:00:00Z'),
      );
    });

    test('does not choose a collector when responsibility is ambiguous', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-trace-2',
        'recolectoresAsignados': [
          {'_id': 'collector-1', 'nombre': 'Luis'},
          {'_id': 'collector-2', 'nombre': 'Marta'},
        ],
      });

      expect(donation.recolectorNombre, isEmpty);
      expect(donation.recolectoresRelacionados, hasLength(2));
    });

    test(
      'parses backend QR responsible collector and fresh location envelope',
      () {
        final donation = ScannedDonationModel.fromJson(
          {'_id': 'donation-backend-qr', 'nombreBien': 'Mochila'},
          envelope: {
            'puntoRecoleccion': {
              '_id': 'point-1',
              'nombre': 'Facultad de Ingeniería',
              'edificio': 'Edificio 16',
              'piso': '2',
              'aula': '203',
              'direccion': 'Campus principal',
            },
            'recolectoresAsignadosAlPunto': [
              {'_id': 'collector-1', 'nombre': 'Luis', 'apellido': 'Vera'},
            ],
            'responsableVigente': {
              '_id': 'collector-1',
              'nombre': 'Luis',
              'apellido': 'Vera',
            },
            'ubicacionResponsable': {
              'estado': 'activo',
              'coordenadas': {'latitud': -0.210145, 'longitud': -78.488712},
              'actualizadoEn': '2026-10-12T12:10:00.000Z',
            },
          },
        );

        expect(donation.edificio, 'Edificio 16');
        expect(donation.piso, '2');
        expect(donation.aula, '203');
        expect(donation.recolectorNombre, 'Luis Vera');
        expect(donation.recolectoresRelacionados, hasLength(1));
        expect(donation.latitudRecolector, -0.210145);
        expect(donation.longitudRecolector, -78.488712);
        expect(donation.gpsActivo, isTrue);
        expect(donation.gpsActualizadoEn, isNotNull);
      },
    );

    test('places collection photos directly below collected status', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-collection-photo-after-status',
        'historial': [
          {'estado': 'recolectada', 'fecha': '2026-10-12T10:00:00Z'},
          {'estado': 'asignada', 'fecha': '2026-10-10T10:00:00Z'},
        ],
        'evidencias': [
          {
            'etapa': 'recepcion',
            'imagenUrl': 'https://images.example/collected.jpg',
            'createdAt': '2026-10-12T09:30:00Z',
          },
        ],
      });

      expect(donation.historial.map((record) => record.status), [
        'asignada',
        'recolectada',
        'Evidencia de recepcion',
      ]);
    });

    test(
      'reads dynamic historical values and the assigned point from the QR envelope',
      () {
        final donation = ScannedDonationModel.fromJson(
          {
            '_id': 'donation-dynamic-trace',
            'estado': 'recolectada',
            'puntoRecoleccionRef': 'point-16',
            'puntoRecoleccion': {'latitud': -0.2102, 'longitud': -78.4887},
            'metadata': {
              'cantidad': 4,
              'campos': {
                'package_state': 'open',
                'legacy_note': 'Conservado del registro anterior',
              },
            },
            'camposSnapshot': [
              {
                'key': 'package_state',
                'label': 'Estado del empaque',
                'type': 'dropdown',
                'active': false,
                'options': [
                  {'value': 'sealed', 'label': 'Sellado'},
                  {'value': 'open', 'label': 'Abierto'},
                ],
                'value': 'sealed',
              },
              {
                'key': 'pieces',
                'label': 'Piezas',
                'type': 'integer',
                'value': 4,
              },
              {
                'key': 'fragile',
                'label': 'Frágil',
                'type': 'yesNo',
                'value': false,
              },
              {
                'key': 'materials',
                'label': 'Materiales',
                'type': 'multiSelect',
                'options': [
                  {'value': 'wood', 'label': 'Madera'},
                  {'value': 'metal', 'label': 'Metal'},
                ],
                'value': ['wood', 'metal'],
              },
              {
                'key': 'optional',
                'label': 'Dato opcional',
                'type': 'shortText',
                'value': null,
              },
            ],
          },
          envelope: {
            'puntoRecoleccion': {
              '_id': 'point-16',
              'nombre': 'Entrada norte',
              'edificioId': 16,
              'nombreEdificio': 'Facultad de Ingeniería',
              'edificio': '16 - Facultad de Ingeniería',
              'piso': '2',
              'aula': '203',
              'latitud': -0.210145,
              'longitud': -78.488712,
            },
          },
        );

        expect(donation.status, DonationStatus.collected);
        expect(donation.campos, hasLength(6));
        expect(
          donation.campos
              .singleWhere((field) => field.key == 'package_state')
              .displayValue,
          'Sellado',
        );
        expect(
          donation.campos
              .singleWhere((field) => field.key == 'fragile')
              .displayValue,
          'No',
        );
        expect(
          donation.campos
              .singleWhere((field) => field.key == 'materials')
              .displayValue,
          'Madera, Metal',
        );
        expect(
          donation.campos
              .singleWhere((field) => field.key == 'legacy_note')
              .displayValue,
          'Conservado del registro anterior',
        );
        expect(
          donation.campos
              .singleWhere((field) => field.key == 'optional')
              .displayValue,
          isEmpty,
        );
        expect(donation.puntoId, 'point-16');
        expect(donation.puntoNombre, 'Entrada norte');
        expect(donation.edificioId, '16');
        expect(donation.nombreEdificio, 'Facultad de Ingeniería');
        expect(donation.piso, '2');
        expect(donation.aula, '203');
        expect(donation.hasPickupCoordinates, isTrue);
        expect(donation.latitudPunto, -0.210145);
        expect(donation.longitudPunto, -78.488712);
      },
    );

    test('reads dynamic answers from legacy JSON metadata', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-legacy-fields',
        'metadata': jsonEncode({
          'campos': {'legacy_measure': 2.5},
        }),
      });

      expect(donation.campos, hasLength(1));
      expect(donation.campos.single.key, 'legacy_measure');
      expect(donation.campos.single.displayValue, '2.5');
    });

    test('does not treat donation GPS coordinates as a pickup point', () {
      final donation = ScannedDonationModel.fromJson(
        {
          '_id': 'donation-home-delivery',
          'puntoRecoleccion': {'latitud': -0.2102, 'longitud': -78.4887},
        },
        envelope: {'puntoRecoleccion': null},
      );

      expect(donation.hasPickupPoint, isFalse);
      expect(donation.hasPickupCoordinates, isFalse);
    });

    testWidgets(
      'trace map pans horizontally and vertically and supports pinch zoom inside the screen',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final donation = ScannedDonationModel.fromJson(
          {
            '_id': 'donation-trace-visible',
            'estado': 'recolectada',
            'camposSnapshot': [
              {
                'key': 'package_state',
                'label': 'Estado del empaque',
                'type': 'dropdown',
                'active': false,
                'options': [
                  {'value': 'sealed', 'label': 'Sellado'},
                ],
                'value': 'sealed',
              },
            ],
          },
          envelope: {
            'puntoRecoleccion': {
              '_id': 'point-16',
              'nombre': 'Entrada norte',
              'edificioId': 16,
              'nombreEdificio': 'Facultad de Ingeniería',
              'piso': '2',
              'aula': '203',
              'latitud': -0.210145,
              'longitud': -78.488712,
            },
            'ubicacionResponsable': {
              'estado': 'activo',
              'coordenadas': {'latitud': -0.211, 'longitud': -78.489},
            },
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ScannedDonationPage(
              donation: donation,
              viewerRole: 'recolector',
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Estado del empaque'), findsOneWidget);
        expect(find.text('Sellado'), findsOneWidget);
        expect(find.text('Recolectada'), findsOneWidget);
        expect(find.byType(DonationQrWidget), findsOneWidget);
        expect(
          find.text(
            'Alerta: la ubicación GPS del recolector está fuera del campus EPN.',
          ),
          findsNothing,
        );
        expect(find.textContaining('Edificio 16'), findsNWidgets(2));
        expect(find.textContaining('Facultad de Ingeniería'), findsNWidgets(2));
        expect(find.textContaining('Piso 2'), findsNWidgets(2));
        expect(find.textContaining('Aula 203'), findsNWidgets(2));

        final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
        final expectedBounds = LatLngBounds.fromPoints([
          ...epnCampusBoundary,
          const LatLng(-0.211, -78.489),
          const LatLng(-0.210145, -78.488712),
        ]);
        expect(map.options.initialCenter, expectedBounds.center);
        expect(map.options.cameraConstraint, isA<ContainCameraCenter>());
        expect(map.options.minZoom, isNotNull);
        expect(map.options.minZoom!, lessThan(map.options.initialZoom));
        expect(
          map.options.interactionOptions.flags & InteractiveFlag.drag,
          isNot(0),
        );
        expect(
          map.options.interactionOptions.flags & InteractiveFlag.pinchZoom,
          isNot(0),
        );
        final markerLayer = tester.widget<MarkerLayer>(
          find.byType(MarkerLayer),
        );
        expect(markerLayer.markers.map((marker) => marker.point), [
          const LatLng(-0.211, -78.489),
          const LatLng(-0.210145, -78.488712),
        ]);

        final cameraController = map.mapController!;
        final mapEvents = <MapEvent>[];
        final mapEventSubscription = cameraController.mapEventStream.listen(
          mapEvents.add,
        );
        addTearDown(mapEventSubscription.cancel);
        final scrollable = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(RefreshIndicator),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final parentScrollOffset = scrollable.position.pixels;
        final mapFinder = find.byKey(
          const ValueKey('donation-trace-location-map'),
        );
        var previousCenter = cameraController.camera.center;

        await tester.drag(mapFinder, const Offset(-100, 0));
        await tester.pumpAndSettle();
        expect(
          cameraController.camera.center.longitude,
          isNot(previousCenter.longitude),
        );
        expect(scrollable.position.pixels, parentScrollOffset);
        previousCenter = cameraController.camera.center;

        await tester.drag(mapFinder, const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(
          cameraController.camera.center.latitude,
          isNot(previousCenter.latitude),
        );
        expect(scrollable.position.pixels, parentScrollOffset);

        Future<void> performPinch(double factor) async {
          final center = tester.getCenter(mapFinder);
          final firstPointer = await tester.startGesture(
            center + const Offset(-24, 0),
            pointer: 1,
          );
          final secondPointer = await tester.startGesture(
            center + const Offset(24, 0),
            pointer: 2,
          );
          await tester.pump(const Duration(milliseconds: 16));
          for (var step = 1; step <= 4; step++) {
            final progress = (factor - 1) * step / 4;
            await firstPointer.moveTo(center + Offset(-24 * (1 + progress), 0));
            await secondPointer.moveTo(center + Offset(24 * (1 + progress), 0));
            await tester.pump(const Duration(milliseconds: 16));
          }
          await firstPointer.up();
          await secondPointer.up();
          await tester.pumpAndSettle();
        }

        final zoomBeforeIn = cameraController.camera.zoom;
        mapEvents.clear();
        await performPinch(1.5);
        debugPrint(
          'Pinch map events: ${mapEvents.map((event) => event.runtimeType).toList()}',
        );
        expect(cameraController.camera.zoom, greaterThan(zoomBeforeIn));

        final zoomBeforeOut = cameraController.camera.zoom;
        await performPinch(0.5);
        expect(cameraController.camera.zoom, lessThan(zoomBeforeOut));

        final centerBeforeContinuousDrag = cameraController.camera.center;
        await tester.drag(mapFinder, const Offset(70, 40));
        await tester.pumpAndSettle();
        expect(
          cameraController.camera.center,
          isNot(centerBeforeContinuousDrag),
        );
        expect(scrollable.position.pixels, parentScrollOffset);
      },
    );

    test('retains the last coordinates when the backend marks GPS stale', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-stale-gps',
        'ubicacionResponsable': {
          'estado': 'desactualizado',
          'coordenadas': {'latitud': -0.210145, 'longitud': -78.488712},
          'actualizadoEn': '2026-10-12T12:10:00.000Z',
        },
      });

      expect(donation.hasCollectorCoordinates, isTrue);
      expect(donation.latitudRecolector, -0.210145);
      expect(donation.longitudRecolector, -78.488712);
      expect(donation.gpsActivo, isFalse);
      expect(donation.gpsActualizadoEn, isNotNull);
    });

    testWidgets(
      'collector detail map includes the reported collector location outside EPN',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final donation = ScannedDonationModel.fromJson({
          '_id': 'donation-location-outside-campus',
          'ubicacionResponsable': {
            'estado': 'fuera',
            'coordenadas': {'latitud': -0.3, 'longitud': -78.6},
            'actualizadoEn': '2026-10-12T12:10:00.000Z',
          },
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ScannedDonationLocationSection(
                donation: donation,
                pointLabel: 'Punto asignado',
                showCollectorLocationOutsideCampus: true,
              ),
            ),
          ),
        );
        await tester.pump();

        final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
        final bounds = (map.options.cameraConstraint as ContainCamera).bounds;
        const reportedLocation = LatLng(-0.3, -78.6);
        expect(map.options.initialCenter, bounds.center);
        expect(map.options.initialZoom, map.options.minZoom);
        expect(
          find.text(
            'Alerta: la ubicación GPS del recolector está fuera del campus EPN.',
          ),
          findsOneWidget,
        );
        expect(bounds.south, lessThanOrEqualTo(reportedLocation.latitude));
        expect(bounds.north, greaterThanOrEqualTo(reportedLocation.latitude));
        expect(bounds.west, lessThanOrEqualTo(reportedLocation.longitude));
        expect(bounds.east, greaterThanOrEqualTo(reportedLocation.longitude));

        final markerLayer = tester.widget<MarkerLayer>(
          find.byType(MarkerLayer),
        );
        expect(markerLayer.markers.single.point, reportedLocation);
      },
    );
  });

  testWidgets('donor donation card shows only the simple summary', (
    tester,
  ) async {
    final donation = Donation(
      id: 'donation-summary',
      nombreBien: 'Mochila',
      categoria: 'Útiles',
      campanaNombre: 'Campaña escolar',
      estadoRaw: 'pendiente',
      createdAt: DateTime(2026, 11, 1, 12),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DonationCard(
            donation: donation,
            onTap: () {},
            simpleDonorSummary: true,
          ),
        ),
      ),
    );

    expect(find.text('Mochila'), findsOneWidget);
    expect(find.text('Campaña escolar'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.textContaining('Registrada:'), findsOneWidget);
    expect(find.text('Útiles'), findsNothing);
    expect(find.text('Cantidad: 3'), findsNothing);
  });

  testWidgets(
    'donor detail shows donor data and reports missing collector GPS',
    (tester) async {
      final donation = DonationModel.fromJson({
        '_id': 'donation-detail-1',
        'campana': {'_id': 'campaign-1', 'nombre': 'Campaña escolar'},
        'categoria': 'Útiles',
        'subcategoria': 'Cuadernos',
        'nombreBien': 'Mochila',
        'descripcion': 'Mochila en buen estado',
        'cantidad': 2,
        'estado': 'asignada',
        'createdAt': '2026-11-01T12:00:00Z',
        'puntoRecoleccion': {
          '_id': 'point-1',
          'nombre': 'Facultad de Ingeniería',
        },
        'recolector': {
          '_id': 'collector-1',
          'nombre': 'Luis',
          'apellido': 'Vera',
        },
      });
      final repository = _DonorDonationRepository([donation]);
      final bloc = DonorDonationsBloc(
        getMyUseCase: GetMyDonationsUseCase(repository),
        saveUseCase: SaveDonationUseCase(repository),
        deleteUseCase: DeleteDonationUseCase(repository),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            home: DonorDonationDetailPage(
              donationId: 'donation-detail-1',
              getDonationByIdUseCase: GetDonationByIdUseCase(repository),
            ),
          ),
        ),
      );
      bloc.add(const DonorDonationsRequested());
      await tester.pumpAndSettle();

      expect(find.text('donation-detail-1'), findsOneWidget);
      final detailList = tester.widget<ListView>(find.byType(ListView).first);
      final detailChildren =
          (detailList.childrenDelegate as SliverChildListDelegate).children;
      final qrIndex = detailChildren.indexWhere(
        (child) => child is DonationQrWidget,
      );
      final editIndex = detailChildren.indexWhere(
        (child) => child.key == const ValueKey('donor-edit-donation'),
      );
      final deleteIndex = detailChildren.indexWhere(
        (child) => child.key == const ValueKey('donor-delete-donation'),
      );
      expect(qrIndex, greaterThanOrEqualTo(0));
      expect(editIndex, greaterThan(qrIndex));
      expect(deleteIndex, greaterThan(editIndex));
      expect(find.text('Campaña escolar'), findsNothing);
      expect(find.text('Útiles'), findsOneWidget);
      expect(find.text('Cuadernos'), findsOneWidget);
      expect(find.text('Mochila en buen estado'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pumpAndSettle();
      expect(find.byType(DonationQrWidget), findsOneWidget);
      expect(find.text('Editar donación'), findsOneWidget);
      expect(find.text('Cancelar donación'), findsOneWidget);
      final editButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('donor-edit-donation')),
      );
      expect(editButton.onPressed, isNotNull);
      expect(
        find.byKey(const ValueKey('donor-delete-donation')),
        findsOneWidget,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, 450));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'La ubicación GPS del recolector no está disponible',
        ),
        findsOneWidget,
      );
      expect(find.text('Asignada'), findsNothing);
      expect(find.text('Luis Vera'), findsNothing);
    },
  );

  testWidgets('donor donation detail hides campaign registration and trace', (
    tester,
  ) async {
    final donation = DonationModel.fromJson({
      '_id': 'donation-campaign-delivery-detail',
      'estado': 'entregada',
      'historialEstados': [
        {'estado': 'entregada', 'fecha': '2026-11-02T12:00:00Z'},
      ],
      'campana': {
        '_id': 'campaign-delivery-detail',
        'nombre': 'Campaña escolar',
        'entregaGeneral': {
          'recibeNombre': 'María Pérez',
          'recibeIdentificacion': '1712345678',
          'recibeInstitucion': 'Fundación Ejemplo',
          'fecha': '2026-11-02T12:00:00Z',
        },
      },
    });
    final repository = _DonorDonationRepository([donation]);
    final bloc = DonorDonationsBloc(
      getMyUseCase: GetMyDonationsUseCase(repository),
      saveUseCase: SaveDonationUseCase(repository),
      deleteUseCase: DeleteDonationUseCase(repository),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          home: DonorDonationDetailPage(
            donationId: donation.id,
            getDonationByIdUseCase: GetDonationByIdUseCase(repository),
          ),
        ),
      ),
    );
    bloc.add(const DonorDonationsRequested());
    await tester.pumpAndSettle();

    expect(find.text('Registro de entrega de campaña'), findsNothing);
    expect(find.text('Historial y trazabilidad'), findsNothing);
    expect(find.text('María Pérez'), findsNothing);
    expect(find.text('1712345678'), findsNothing);
    expect(find.text('Fundación Ejemplo'), findsNothing);
  });

  testWidgets('donor detail displays the collector GPS for its donation', (
    tester,
  ) async {
    const collectorLocation = LatLng(-0.3, -78.6);
    final donation = DonationModel.fromJson({
      '_id': 'donation-detail-with-gps',
      'estado': 'recolectada',
      'recolector': {
        '_id': 'collector-1',
        'nombre': 'Ana',
        'apellido': 'Pérez',
      },
      'ubicacionRecolector': {
        'coordenadas': {
          'latitud': collectorLocation.latitude,
          'longitud': collectorLocation.longitude,
        },
        'estado': 'activo',
        'capturadoEn': DateTime.now().toUtc().toIso8601String(),
      },
    });
    final repository = _DonorDonationRepository([donation]);
    final bloc = DonorDonationsBloc(
      getMyUseCase: GetMyDonationsUseCase(repository),
      saveUseCase: SaveDonationUseCase(repository),
      deleteUseCase: DeleteDonationUseCase(repository),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          home: DonorDonationDetailPage(
            donationId: donation.id,
            getDonationByIdUseCase: GetDonationByIdUseCase(repository),
          ),
        ),
      ),
    );
    bloc.add(const DonorDonationsRequested());
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Ubicación actual del recolector'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(markerLayer.markers.single.point, collectorLocation);
    expect(
      find.textContaining('Coordenadas: -0.300000, -78.600000'),
      findsOneWidget,
    );
  });

  testWidgets('donor detail hides cancellation after collection', (
    tester,
  ) async {
    final donation = DonationModel.fromJson({
      '_id': 'donation-collected-detail',
      'estado': 'recolectada',
    });
    final repository = _DonorDonationRepository([donation]);
    final bloc = DonorDonationsBloc(
      getMyUseCase: GetMyDonationsUseCase(repository),
      saveUseCase: SaveDonationUseCase(repository),
      deleteUseCase: DeleteDonationUseCase(repository),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(
          home: DonorDonationDetailPage(
            donationId: 'donation-collected-detail',
          ),
        ),
      ),
    );
    bloc.add(const DonorDonationsRequested());
    await tester.pumpAndSettle();

    expect(find.text('Cancelar donación'), findsNothing);
    expect(find.byKey(const ValueKey('donor-delete-donation')), findsNothing);
  });

  testWidgets('my donations cards do not show edit or cancel actions', (
    tester,
  ) async {
    final editable = DonationModel.fromJson({
      '_id': 'donation-card-editable',
      'nombreBien': 'Mochila editable',
      'estado': 'asignada',
      'evidencias': [
        {
          'etapa': 'recepcion',
          'imagenUrl': 'https://images.example/trace-photo.jpg',
        },
      ],
    });
    final notEditable = DonationModel.fromJson({
      '_id': 'donation-card-collected',
      'nombreBien': 'Mochila recolectada',
      'estado': 'recolectada',
    });
    final repository = _DonorDonationRepository([editable, notEditable]);
    final bloc = DonorDonationsBloc(
      getMyUseCase: GetMyDonationsUseCase(repository),
      saveUseCase: SaveDonationUseCase(repository),
      deleteUseCase: DeleteDonationUseCase(repository),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(home: DonorDonationsPage()),
      ),
    );
    bloc.add(const DonorDonationsRequested());
    await tester.pumpAndSettle();

    expect(find.text('Mochila editable'), findsOneWidget);
    expect(find.text('Mochila recolectada'), findsOneWidget);
    expect(find.text('Editar donación'), findsNothing);
    expect(find.text('Cancelar donación'), findsNothing);
    expect(find.text('Fotos de trazabilidad'), findsNothing);
    expect(
      find.byKey(const ValueKey('donor-card-edit-donation-card-collected')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('donor-card-cancel-donation-card-collected')),
      findsNothing,
    );
  });

  test('admin donation reads an external donor registered by a collector', () {
    final donation = AdminDonationModel.fromJson({
      '_id': 'donation-external-admin',
      'donante': null,
      'donanteExterno': {
        'nombreDonante': 'María',
        'apellidoDonante': 'Pérez',
        'telefono': '0991234567',
      },
    });

    expect(donation.donanteNombre, 'María Pérez');
    expect(donation.donanteTelefono, '0991234567');
  });

  test(
    'admin donation parses selected EPN pickup building from API location',
    () {
      final mapLocation = AdminDonationModel.fromJson({
        '_id': 'donation-location-map',
        'ubicacionRecoleccion': {
          'latitude': -0.210145,
          'longitude': -78.488712,
          'buildingId': 16,
          'buildingName': 'Facultad de Ingeniería Eléctrica y Electrónica',
        },
      });
      final encodedLocation = AdminDonationModel.fromJson({
        '_id': 'donation-location-map-encoded',
        'ubicacionRecoleccion':
            '{"buildingId":16,"buildingName":"Facultad de Ingeniería Eléctrica y Electrónica"}',
      });

      expect(mapLocation.collectionBuildingId, 16);
      expect(
        mapLocation.collectionBuildingName,
        'Facultad de Ingeniería Eléctrica y Electrónica',
      );
      expect(encodedLocation.collectionBuildingId, 16);
      expect(
        encodedLocation.collectionBuildingName,
        'Facultad de Ingeniería Eléctrica y Electrónica',
      );
    },
  );

  test('donation model reads delivery history and persistent evidence', () {
    final donation = DonationModel.fromJson({
      '_id': 'donation-delivered',
      'campana': {'_id': 'campaign-1', 'nombre': 'Campaña escolar'},
      'estado': 'entregada',
      'fechaRegistro': '2026-10-12T10:00:00Z',
      'cantidad': 4,
      'entregas': [
        {
          'nombresReceptor': 'Ana',
          'apellidosReceptor': 'Paz',
          'telefonoReceptor': '0991234567',
          'cargoReceptor': 'Directora',
          'descripcionBienes': 'Cuatro cajas de útiles',
          'fecha': '2026-10-13T10:00:00Z',
          'imagenUrl': 'https://example.test/entrega.jpg',
        },
      ],
      'evidencias': [
        {
          'etapa': 'finalizacion',
          'imagenUrl': 'https://example.test/entrega.jpg',
          'recolector': 'collector-1',
        },
      ],
    });

    expect(donation.createdAt, isNotNull);
    expect(donation.nombresReceptor, 'Ana');
    expect(donation.apellidosReceptor, 'Paz');
    expect(donation.telefonoReceptor, '0991234567');
    expect(donation.cargoReceptor, 'Directora');
    expect(donation.descripcionBienesEntregados, 'Cuatro cajas de útiles');
    expect(donation.fechaEntrega, isNotNull);
    expect(donation.evidenciaEntregaUrl, 'https://example.test/entrega.jpg');
    expect(donation.evidences, hasLength(1));
  });

  test('reads collected photos and the four delivery registration fields', () {
    final donation = DonationModel.fromJson({
      '_id': 'donation-reception-delivery-registration',
      'estado': 'entregada',
      'evidencias': [],
      'evidenciasRecoleccion': {
        'fotos': [
          {
            'url': {'secure_url': '/uploads/reception-photo.jpg'},
            'etapa': 'recepcion',
            'fecha': '2026-10-12T10:00:00Z',
          },
        ],
      },
      'entregas': [],
      'entrega': {
        'recibeNombre': 'María Pérez',
        'recibeIdentificacion': '1712345678',
        'recibeInstitucion': 'Fundación Ejemplo',
        'fechaEntrega': '2026-10-13T10:00:00Z',
      },
    });

    expect(donation.evidences, hasLength(1));
    expect(donation.evidences.single.stage, 'recepcion');
    expect(donation.evidences.single.imageUrl, '/uploads/reception-photo.jpg');
    expect(donation.nombresReceptor, 'María Pérez');
    expect(donation.identificacionReceptor, '1712345678');
    expect(donation.institucionReceptor, 'Fundación Ejemplo');
    expect(donation.fechaEntrega, isNotNull);
  });

  test('parses campaign delivery registration from its API envelope', () {
    final delivery = CampaignDelivery.fromJson({
      'data': {
        'entregaGeneral': {
          '_id': 'campaign-delivery-1',
          'recibeNombre': 'María Pérez',
          'recibeIdentificacion': '1712345678',
          'recibeInstitucion': 'Fundación Ejemplo',
          'fecha': '2026-11-02T12:00:00Z',
        },
      },
    });

    expect(delivery.registered, isTrue);
    expect(delivery.receiver, 'María Pérez');
    expect(delivery.recipientIdentification, '1712345678');
    expect(delivery.institution, 'Fundación Ejemplo');
    expect(delivery.date, isNotNull);
  });

  test('QR trace parses reception photo and delivery registration fields', () {
    final donation = ScannedDonationModel.fromJson({
      '_id': 'qr-reception-delivery-registration',
      'estado': 'entregada',
      'historial': [
        {
          'estado': 'recolectada',
          'fecha': '2026-10-12T10:00:00Z',
          'fotos': ['/uploads/qr-reception-photo.jpg'],
        },
      ],
      'entregas': [],
      'entrega': {
        'recibeNombre': 'María Pérez',
        'recibeIdentificacion': '1712345678',
        'recibeInstitucion': 'Fundación Ejemplo',
        'fechaEntrega': '2026-10-13T10:00:00Z',
      },
    });

    expect(donation.evidencias, hasLength(1));
    expect(
      donation.evidencias.single.imageUrl,
      '/uploads/qr-reception-photo.jpg',
    );
    expect(donation.receptorNombre, 'María Pérez');
    expect(donation.receptorIdentificacion, '1712345678');
    expect(donation.receptorInstitucion, 'Fundación Ejemplo');
    expect(donation.fechaEntrega, isNotNull);
  });

  testWidgets('donor delivery shows only the registered recipient details', (
    tester,
  ) async {
    final donation = DonationModel.fromJson({
      '_id': 'donation-delivery-display',
      'entrega': {
        'recibeNombre': 'María Pérez',
        'recibeIdentificacion': '1712345678',
        'recibeInstitucion': 'Fundación Ejemplo',
        'fechaEntrega': '2026-10-13T10:00:00Z',
        'telefonoReceptor': '0990000000',
        'cargoReceptor': 'Directora',
        'descripcionBienes': 'Alimentos',
      },
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DonationDeliverySection(donation: donation)),
      ),
    );

    expect(find.text('María Pérez'), findsOneWidget);
    expect(find.text('1712345678'), findsOneWidget);
    expect(find.text('Fundación Ejemplo'), findsOneWidget);
    expect(find.text('Fecha de entrega'), findsOneWidget);
    expect(find.text('0990000000'), findsNothing);
    expect(find.text('Directora'), findsNothing);
    expect(find.text('Alimentos'), findsNothing);
  });

  test('keeps only matching delivery photos and removes duplicates', () {
    final donation = DonationModel.fromJson({
      '_id': 'donation-evidence-specific',
      'campana': {
        '_id': 'campaign-1',
        'entregaGeneral': {
          '_id': 'campaign-delivery-1',
          'evidencias': [
            {
              'imagenUrl': {'secure_url': '/uploads/campaign-delivery.jpg'},
            },
          ],
        },
      },
      'evidencias': [
        {
          'etapa': 'finalizacion',
          'imagenUrl': '/uploads/donation-delivery.jpg',
        },
        {'etapa': 'recepcion', 'imagenUrl': '/uploads/reception.jpg'},
        {'etapa': 'devolucion', 'imagenUrl': '/uploads/return.jpg'},
      ],
      'entregas': [
        {
          'imagenUrl': {'url': '/uploads/donation-delivery.jpg'},
          'evidencias': [
            {'url': '/uploads/additional-delivery.jpg'},
          ],
        },
      ],
    });

    expect(donation.evidenciaEntregaUrl, '/uploads/donation-delivery.jpg');
    expect(donation.deliveryEvidenceUrls, [
      '/uploads/donation-delivery.jpg',
      '/uploads/additional-delivery.jpg',
      '/uploads/campaign-delivery.jpg',
    ]);
  });

  test('donation model reads pickup building, floor, and classroom', () {
    final donation = DonationModel.fromJson({
      '_id': 'donation-pickup-details',
      'puntoRecoleccion': {
        '_id': 'pickup-1',
        'nombre': 'Punto central',
        'edificioId': 12,
        'nombreEdificio': 'Edificio B',
        'edificio': 'Bloque B',
        'piso': '2',
        'aula': '201',
      },
    });

    expect(donation.puntoRecoleccionNombre, 'Punto central');
    expect(donation.puntoRecoleccionEdificioId, '12');
    expect(donation.puntoRecoleccionNombreEdificio, 'Edificio B');
    expect(donation.puntoRecoleccionEdificio, 'Bloque B');
    expect(donation.puntoRecoleccionPiso, '2');
    expect(donation.puntoRecoleccionAula, '201');
  });

  test(
    'donor campaign delivery is parsed without replacing the assigned collector',
    () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-campaign-delivery',
        'campana': {'_id': 'campaign-1', 'nombre': 'Campaña escolar'},
        'recolector': {
          '_id': 'collector-original',
          'nombre': 'Pepito',
          'apellido': 'López',
        },
        'entregaGeneralCampana': {
          'registrada': true,
          'receptor': 'Fundación beneficiaria',
          'descripcionBienes': 'Útiles escolares entregados a la fundación.',
          'fechaEntrega': '2026-10-12T12:00:00Z',
          'responsablesCampana': [
            {'nombreCompleto': 'Ana Pérez', 'cargo': 'Coordinadora'},
          ],
          'evidencias': [
            {'imagenUrl': 'https://example.test/entrega-general.jpg'},
          ],
        },
      });

      expect(donation.recolectorNombre, 'Pepito López');
      expect(donation.campaignDelivery?.registered, isTrue);
      expect(donation.campaignDelivery?.receiver, 'Fundación beneficiaria');
      expect(
        donation.campaignDelivery?.goodsDescription,
        'Útiles escolares entregados a la fundación.',
      );
      expect(donation.campaignDelivery?.products, isEmpty);
      expect(donation.campaignDelivery?.evidenceUrls, [
        'https://example.test/entrega-general.jpg',
      ]);
    },
  );

  test('admin donation reads the product name and top-level quantity', () {
    final donation = AdminDonationModel.fromJson({
      '_id': 'donation-product',
      'nombreBien': 'Muñeco',
      'descripcion': 'Muñeco en buen estado',
      'cantidad': 6,
    });

    expect(donation.nombreBien, 'Muñeco');
    expect(donation.title, 'Muñeco');
    expect(donation.cantidad, 6);
  });

  group('DonationModel category parsing', () {
    test('parses dated collector GPS separately from the collection point', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-collector-location',
        'recolectorResponsable': {'_id': 'collector-1'},
        'puntoRecoleccion': {
          '_id': 'point-1',
          'ubicacionRecoleccion': {'latitude': -0.25, 'longitude': -78.55},
        },
        'ubicacionRecolector': {
          'coordenadas': {'latitud': -0.21, 'longitud': -78.49},
          'estado': 'activo',
          'capturadoEn': '2026-11-18T12:00:00Z',
        },
      });

      expect(donation.puntoRecoleccionId, 'point-1');
      expect(donation.hasCollector, isTrue);
      expect(donation.hasCollectorCoordinates, isTrue);
      expect(donation.latitudRecolector, -0.21);
      expect(donation.longitudRecolector, -78.49);
      expect(donation.gpsRecolectorActivo, isTrue);
      expect(donation.gpsRecolectorActualizadoEn, isNotNull);
    });

    test(
      'does not use pickup coordinates when collector GPS is unavailable',
      () {
        final donation = DonationModel.fromJson({
          '_id': 'donation-no-collector-location',
          'puntoRecoleccion': {
            '_id': 'point-1',
            'ubicacionRecoleccion': {'latitude': -0.25, 'longitude': -78.55},
          },
        });

        expect(donation.hasCollectorCoordinates, isFalse);
        expect(donation.latitudRecolector, isNull);
        expect(donation.longitudRecolector, isNull);
      },
    );

    test('parses donation state history in chronological order', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-history',
        'historialEstados': [
          {
            'estado': 'entregada',
            'fecha': '2026-10-12T12:00:00Z',
            'observaciones': 'Entregada a beneficiario',
          },
          {
            'estado': 'asignada',
            'fecha': '2026-10-10T12:00:00Z',
            'rolResponsable': 'admin',
          },
        ],
      });

      expect(donation.statusHistory.map((entry) => entry.status), [
        'asignada',
        'entregada',
      ]);
      expect(
        donation.statusHistory.last.observations,
        'Entregada a beneficiario',
      );
    });

    test('parses evidence independently for each process stage', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-evidence',
        'evidencias': [
          {
            '_id': 'evidence-reception',
            'recolectorId': {'_id': 'collector-1'},
            'etapa': 'recepcion',
            'imagen': {'secure_url': 'https://example.test/reception.jpg'},
            'createdAt': '2026-10-12T12:15:00Z',
          },
          {
            'id': 'evidence-completion',
            'collectorId': 'collector-2',
            'stage': 'finalizacion',
            'url': 'https://example.test/completion.jpg',
            'fecha': '2026-10-12T13:15:00Z',
          },
          {
            'id': 'evidence-return',
            'etapa': 'devolucion',
            'imagen': 'https://example.test/return.jpg',
          },
        ],
      });

      expect(donation.evidences, hasLength(3));
      expect(donation.evidences.map((evidence) => evidence.stage), [
        'recepcion',
        'finalizacion',
        'devolucion',
      ]);
      expect(donation.evidences.first.collectorId, 'collector-1');
      expect(
        donation.evidences.first.imageUrl,
        'https://example.test/reception.jpg',
      );
      expect(donation.evidences.first.registeredAt, isNotNull);
    });

    test('parses dynamic category field definitions and options', () {
      final field = DonationCategoryField.fromJson({
        'key': 'expiry_date',
        'label': 'Fecha de caducidad',
        'type': 'date',
        'required': true,
        'order': 3,
        'active': true,
      });
      final selectField = DonationCategoryField.fromJson({
        'clave': 'package_state',
        'etiqueta': 'Estado del empaque',
        'tipo': 'lista_desplegable',
        'opciones': [
          {'value': 'sealed', 'label': 'Sellado'},
          {'value': 'open', 'label': 'Abierto'},
        ],
      });

      expect(field.type, DonationCategoryFieldType.date);
      expect(field.required, isTrue);
      expect(field.order, 3);
      expect(selectField.key, 'package_state');
      expect(selectField.options.map((option) => option.label), [
        'Sellado',
        'Abierto',
      ]);
    });

    test('reads dynamic answers from historical metadata', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-dynamic',
        'metadata': jsonEncode({
          'cantidad': 5,
          'campos': {'expiry_date': '2027-01-30'},
        }),
      });

      expect(donation.cantidad, 5);
      expect(donation.metadata['campos'], {'expiry_date': '2027-01-30'});
    });

    test('external donor payload excludes donor address', () {
      const donor = ExternalDonorInput(
        nombre: 'María',
        apellido: 'Pérez',
        telefono: '0991234567',
      );

      expect(donor.toJson(), {
        'nombre': 'María',
        'apellido': 'Pérez',
        'telefono': '0991234567',
      });
      expect(donor.toJson().containsKey('direccion'), isFalse);
    });

    test('reads category name and ID from populated category data', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-1',
        'categoria': {'_id': 'category-1', 'nombre': 'Mochilas'},
      });

      expect(donation.categoria, 'Mochilas');
      expect(donation.categoriaId, 'category-1');
    });

    test('preserves a legacy textual category label', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-2',
        'categoria': 'Útiles',
        'categoriaRef': null,
      });

      expect(donation.categoria, 'Útiles');
      expect(donation.categoriaId, isEmpty);
    });

    test('external donor JSON contains only the requested donor fields', () {
      const donor = ExternalDonorInput(
        nombre: 'Ana',
        apellido: 'Pérez',
        telefono: '0991234567',
      );

      expect(donor.toJson(), {
        'nombre': 'Ana',
        'apellido': 'Pérez',
        'telefono': '0991234567',
      });
    });

    test('reads campaign title when the populated campaign uses titulo', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-campaign',
        'campana': {'_id': 'campaign-1', 'titulo': 'Campaña escolar'},
      });

      expect(donation.campanaId, 'campaign-1');
      expect(donation.campanaNombre, 'Campaña escolar');
    });

    test('reads campaign and point IDs from notification-style aliases', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-campaign-aliases',
        'campania_id': 'campaign-2',
        'punto_id': 'point-2',
      });

      expect(donation.campanaId, 'campaign-2');
      expect(donation.puntoRecoleccionId, 'point-2');
    });

    test('marks donations from a closed campaign as read-only', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-closed-campaign',
        'estado': 'asignada',
        'campana': {'_id': 'campaign-closed', 'cerrada': true},
      });

      expect(donation.campanaCerrada, isTrue);
      expect(donation.canModify, isFalse);
      expect(donation.canCancel, isFalse);
    });

    test('reads external donor aliases returned by the backend', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-external',
        'donanteExterno': {
          'nombreDonante': 'María',
          'apellidoDonante': 'Pérez',
        },
      });

      expect(donation.nombreCompletoDonante, 'María Pérez');
    });

    test('reads the image URL returned by the backend', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-image',
        'imagenUrl': 'https://res.cloudinary.com/demo/donacion.jpg',
      });

      expect(
        donation.imagenUrl,
        'https://res.cloudinary.com/demo/donacion.jpg',
      );
    });
  });

  group('Donation status labels', () {
    test('recognizes collection, classification and delivery stages', () {
      expect(donationStatusFromString('Recolectada'), DonationStatus.collected);
      expect(
        donationStatusFromString('Clasificada'),
        DonationStatus.classified,
      );
      expect(donationStatusFromString('En entrega'), DonationStatus.inDelivery);
      expect(donationStatusFromString('Entregada'), DonationStatus.delivered);
    });

    test('recognizes backend status values with underscores and accents', () {
      expect(donationStatusFromString('en_entrega'), DonationStatus.inDelivery);
      expect(
        donationStatusFromString('pendiente_recoleccion'),
        DonationStatus.pendingPickup,
      );
      expect(
        donationStatusFromString('pending_pickup'),
        DonationStatus.pendingPickup,
      );
      expect(donationStatusFromString('asignado'), DonationStatus.assigned);
      expect(
        donationStatusFromString('pendiente_recoleccion').label,
        'Pendiente de recolección',
      );
      expect(donationStatusFromString('devolución'), DonationStatus.returning);
      expect(donationStatusFromString('devuelta'), DonationStatus.returned);
    });
  });

  group('Donation editability', () {
    test(
      'allows editing while pending or assigned, but not after collection',
      () {
        final pending = DonationModel.fromJson({
          '_id': 'donation-pending',
          'estado': 'pendiente',
        });
        final assigned = DonationModel.fromJson({
          '_id': 'donation-assigned',
          'estado': 'asignada',
        });
        final assignedWithInactiveCampaign = DonationModel.fromJson({
          '_id': 'donation-assigned-inactive-campaign',
          'estado': 'asignada',
          'campana': {'_id': 'campaign-1', 'activa': false},
        });
        final collected = DonationModel.fromJson({
          '_id': 'donation-collected',
          'estado': 'recolectada',
        });
        final closedCampaign = DonationModel.fromJson({
          '_id': 'donation-closed-campaign',
          'estado': 'asignada',
          'campana': {
            '_id': 'campaign-1',
            'estado': 'finalizada',
            'entregaGeneralRegistrada': true,
          },
        });

        expect(pending.canModify, isTrue);
        expect(assigned.canModify, isTrue);
        expect(assignedWithInactiveCampaign.canModify, isTrue);
        expect(assignedWithInactiveCampaign.status, DonationStatus.assigned);
        expect(collected.canModify, isFalse);
        expect(closedCampaign.canModify, isFalse);
      },
    );
  });

  group('Collector assignment state', () {
    test('external donations appear assigned when backend assigns them', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-external-assigned',
        'tipo': 'fisica',
        'estado': 'asignada',
        'donanteExterno': {'nombre': 'Ana', 'apellido': 'Pérez'},
        'registradoPorRecolector': {'_id': 'collector-1'},
      });

      expect(donation.status, DonationStatus.assigned);
      expect(donation.collectorStatus, DonationStatus.assigned);
    });

    test('does not project another donor pending donation as assigned', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-pending',
        'estado': 'pendiente',
      });

      expect(donation.collectorStatus, DonationStatus.pending);
    });
  });

  group('Automatic collection assignment parsing', () {
    test('reads the assigned point and explicit responsible collector', () {
      final donation = DonationModel.fromJson({
        '_id': 'donation-assigned',
        'estado': 'asignada',
        'puntoRecoleccionRef': {
          '_id': 'point-1',
          'nombre': 'Punto de recepción',
          'direccion': 'Edificio 16, entrada norte',
          'referenciasLugar': 'Junto a recepción',
          'telefonoContacto': '022222222',
        },
        'recolectoresAsignados': [
          {'_id': 'collector-1', 'nombre': 'Luis', 'apellido': 'Vera'},
          {
            '_id': 'collector-2',
            'nombre': 'Marta',
            'apellido': 'Paz',
            'responsable': true,
            'telefono': '0999999999',
          },
        ],
      });

      expect(donation.puntoRecoleccionId, 'point-1');
      expect(donation.puntoRecoleccionNombre, 'Punto de recepción');
      expect(donation.puntoRecoleccionDireccion, 'Edificio 16, entrada norte');
      expect(donation.puntoRecoleccionReferencias, 'Junto a recepción');
      expect(donation.puntoRecoleccionTelefono, '022222222');
      expect(donation.recolectorId, 'collector-2');
      expect(donation.recolectorNombre, 'Marta Paz');
      expect(donation.recolectorTelefono, '0999999999');
      expect(donation.status, DonationStatus.assigned);
    });

    test(
      'does not pick an arbitrary collector when assignment is ambiguous',
      () {
        final donation = DonationModel.fromJson({
          '_id': 'donation-unassigned',
          'recolectoresAsignados': [
            {'_id': 'collector-1', 'nombre': 'Luis'},
            {'_id': 'collector-2', 'nombre': 'Marta'},
          ],
        });

        expect(donation.recolectorId, isEmpty);
        expect(donation.recolectorNombre, isEmpty);
      },
    );
  });

  group('Collector transition endpoints', () {
    test('uses the confirmed donation state routes', () {
      expect(DonationEndpoints.collect('d-1'), '/api/donacion/d-1/recolectar');
      expect(DonationEndpoints.classify('d-1'), '/api/donacion/d-1/clasificar');
      expect(
        DonationEndpoints.startDelivery('d-1'),
        '/api/donacion/d-1/iniciar-entrega',
      );
      expect(
        DonationEndpoints.returnDonation('d-1'),
        '/api/donacion/d-1/devolucion',
      );
      expect(DonationEndpoints.deliver('d-1'), '/api/donacion/d-1/entregar');
      expect(
        DonationEndpoints.markPendingPickup('d-1'),
        '/api/donacion/d-1/pendiente-recoleccion',
      );
    });
  });

  group('Collector process label', () {
    test('keeps canonical pending and assigned states distinct', () {
      expect(DonationStatus.pending.label, 'Pendiente');
      expect(DonationStatus.assigned.label, 'Asignada');
      expect(collectorStatusLabel(DonationStatus.pending), 'Pendiente');
      expect(collectorStatusLabel(DonationStatus.assigned), 'Asignada');
      expect(
        collectorStatusLabel(DonationStatus.pendingPickup),
        'Pendiente de recolección',
      );
      expect(
        collectorDisplayStatus(DonationStatus.assigned),
        DonationStatus.assigned,
      );
    });
  });

  group('Scanned donation details', () {
    test('parses image and address from the QR response', () {
      final donation = ScannedDonationModel.fromJson({
        '_id': 'donation-qr',
        'campana': {'titulo': 'Campaña escolar'},
        'categoria': {'nombre': 'Útiles'},
        'imagen': {'secure_url': 'https://images.example.test/donation.jpg'},
        'direccionEntrega': 'Av. Principal 123',
      });

      expect(donation.imagenUrl, 'https://images.example.test/donation.jpg');
      expect(donation.direccionEntrega, 'Av. Principal 123');
      expect(donation.campanaNombre, 'Campaña escolar');
      expect(donation.categoria, 'Útiles');
    });
  });
}

class _DonorDonationRepository implements DonationRepository {
  final List<Donation> donations;

  _DonorDonationRepository(this.donations);

  @override
  Future<List<Donation>> getMyDonations() async => donations;

  @override
  Future<Donation> getDonationById(String id) async =>
      donations.firstWhere((donation) => donation.id == id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
