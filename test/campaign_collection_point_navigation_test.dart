import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';

import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_collection_point_detail_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_assignments_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_collection_points_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/collector_profile_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/epn_campus_map.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';

void main() {
  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  const connectivityChannel = MethodChannel(
    'dev.fluttercommunity.plus/connectivity',
  );
  late DioClient dioClient;

  setUp(() async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:8000');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          connectivityChannel,
          (_) async => <String>['wifi'],
        );
    await sl.reset();

    dioClient = DioClient(TokenStorage(const FlutterSecureStorage()));
    dioClient.dio.httpClientAdapter = _TestAdapter();
    sl.registerSingleton<DioClient>(dioClient);
  });

  tearDown(() async {
    await dioClient.dispose();
    await sl.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(connectivityChannel, null);
  });

  testWidgets('tapping an assigned collector opens their independent profile', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCollectionPointDetailPage(
          campaignId: 'campaign-1',
          campaignName: 'Campaña escolar',
          point: const CampaignCollectionPoint(
            id: 'point-1',
            campaignId: 'campaign-1',
            edificio: '16 - Facultad de Ingeniería',
            piso: '2',
            aula: '203',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(EpnCampusMap), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    await tester.scrollUntilVisible(find.text('Ampliar plano'), 250);
    await tester.tap(find.text('Ampliar plano'));
    await tester.pumpAndSettle();
    expect(find.text('Plano de la EPN'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Recolectores asignados'), 250);
    await tester.pumpAndSettle();
    final visibleText = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .whereType<String>()
        .join(' | ');
    expect(find.text('Ana Pérez'), findsOneWidget, reason: visibleText);
    expect(find.text('Detalle del punto'), findsOneWidget);
    await tester.tap(find.text('Ana Pérez'));
    await tester.pumpAndSettle();

    expect(find.byType(CollectorProfilePage), findsOneWidget);
    expect(find.text('Perfil del recolector'), findsOneWidget);
    expect(find.text('ana@example.test'), findsOneWidget);
    expect(find.text('Quito'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No hay una ubicación GPS activa registrada para este punto.'),
      250,
    );
    expect(
      find.text('No hay una ubicación GPS activa registrada para este punto.'),
      findsOneWidget,
    );
    expect(find.byType(FlutterMap), findsNothing);
  });

  testWidgets('stale coordinates are not shown as a current outside location', (
    tester,
  ) async {
    dioClient.dio.httpClientAdapter = _TestAdapter(staleLocation: true);

    await tester.pumpWidget(
      MaterialApp(
        home: CollectorProfilePage(
          collector: const AssignedCollector(
            id: 'collector-1',
            nombre: 'Ana',
            apellido: 'Pérez',
          ),
          campaignId: 'campaign-1',
          campaignName: 'Campaña escolar',
          point: const CampaignCollectionPoint(
            id: 'point-1',
            campaignId: 'campaign-1',
            edificio: '16',
            piso: '2',
            aula: '203',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    expect(
      find.textContaining(
        'Se conserva en el mapa, pero no se considera una ubicación actual.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('fuera del área autorizada'), findsNothing);
    expect(find.byType(FlutterMap), findsOneWidget);
  });

  testWidgets('admin profile displays the newest matching collector location', (
    tester,
  ) async {
    dioClient.dio.httpClientAdapter = _TestAdapter(multipleLocations: true);

    await tester.pumpWidget(
      MaterialApp(
        home: CollectorProfilePage(
          collector: const AssignedCollector(
            id: 'collector-1',
            nombre: 'Ana',
            apellido: 'Pérez',
          ),
          campaignId: 'campaign-1',
          campaignName: 'Campaña escolar',
          point: const CampaignCollectionPoint(
            id: 'point-1',
            campaignId: 'campaign-1',
            edificio: '16',
            piso: '2',
            aula: '203',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    expect(
      find.text('Coordenadas registradas: -0.212, -78.49'),
      findsOneWidget,
    );
    expect(find.text('Coordenadas registradas: -0.5, -78.8'), findsNothing);
  });

  testWidgets('finalized campaign assignments remain visible and read-only', (
    tester,
  ) async {
    dioClient.dio.httpClientAdapter = _AssignmentsTestAdapter();

    await tester.pumpWidget(
      const MaterialApp(
        home: CampaignAssignmentsPage(
          campaignId: 'campaign-1',
          campaignName: 'Campaña finalizada',
          campaignFinalized: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Campaña finalizada'), findsWidgets);
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.textContaining('Recolector principal'), findsOneWidget);
    expect(find.text('Reasignar'), findsNothing);
    expect(find.text('Agregar recolector'), findsNothing);
  });

  testWidgets('distribution failure shows endpoint details and keeps points', (
    tester,
  ) async {
    dioClient.dio.httpClientAdapter = _AssignmentsTestAdapter(
      failDistribution: true,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: CampaignAssignmentsPage(
          campaignId: 'campaign-1',
          campaignName: 'Campaña finalizada',
          campaignFinalized: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('16 - Ingeniería / 2 / 203'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '/distribucion-recolectores (HTTP 403): Campaña finalizada',
      ),
      findsOneWidget,
    );
  });

  testWidgets('points failure still shows assignments from distribution', (
    tester,
  ) async {
    dioClient.dio.httpClientAdapter = _AssignmentsTestAdapter(failPoints: true);

    await tester.pumpWidget(
      const MaterialApp(
        home: CampaignAssignmentsPage(
          campaignId: 'campaign-1',
          campaignName: 'Campaña finalizada',
          campaignFinalized: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(
      find.textContaining('/puntos (HTTP 403): Campaña finalizada'),
      findsOneWidget,
    );
  });

  testWidgets('adding a point from the points page explains edit flow', (
    tester,
  ) async {
    dioClient.dio.httpClientAdapter = _EmptyCollectionPointsAdapter();

    await tester.pumpWidget(
      const MaterialApp(
        home: CampaignCollectionPointsPage(campaignId: 'campaign-1'),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.text('Agregar punto'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Agregar punto de recolección'), findsOneWidget);
    expect(
      find.textContaining('selecciona “Editar campaña”'),
      findsOneWidget,
    );
  });
}

class _EmptyCollectionPointsAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode({'campanaId': 'campaign-1', 'puntos': <dynamic>[]}),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

class _TestAdapter implements HttpClientAdapter {
  final bool staleLocation;
  final bool multipleLocations;

  _TestAdapter({this.staleLocation = false, this.multipleLocations = false});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final data = options.path.endsWith('/distribucion-recolectores')
        ? {
            'campanaId': 'campaign-1',
            'puntos': [
              {
                'id': 'point-1',
                'recolectores': [
                  {
                    '_id': 'collector-1',
                    'nombre': 'Ana',
                    'apellido': 'Pérez',
                    'email': 'ana@example.test',
                    'telefono': '0990000000',
                    'direccion': 'Quito',
                    'status': true,
                    'aprobado': true,
                    'confirmEmail': true,
                  },
                ],
              },
            ],
          }
        : {
            'campanaId': 'campaign-1',
            'ubicaciones': [
              if (multipleLocations)
                {
                  'recolector': {'_id': 'collector-1'},
                  'punto': {'_id': 'point-1'},
                  'estado': 'activo',
                  'coordenadas': {'latitud': -0.5, 'longitud': -78.8},
                  'capturadoEn': '2026-01-01T10:00:00.000Z',
                  'actualizadoEn': '2026-01-01T10:00:01.000Z',
                },
              {
                'recolector': {'_id': 'collector-1'},
                'punto': {'_id': 'point-1'},
                'estado': staleLocation || multipleLocations
                    ? 'activo'
                    : 'inactivo',
                'coordenadas': staleLocation
                    ? {'latitud': -0.5, 'longitud': -78.8}
                    : multipleLocations
                    ? {'latitud': -0.212, 'longitud': -78.490}
                    : null,
                if (multipleLocations)
                  'capturadoEn': '${DateTime.now().toUtc().toIso8601String()}',
                'actualizadoEn': staleLocation
                    ? '2020-01-01T00:00:00.000Z'
                    : multipleLocations
                    ? DateTime.now().toUtc().toIso8601String()
                    : null,
              },
            ],
          };
    return ResponseBody.fromString(
      jsonEncode(data),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _AssignmentsTestAdapter implements HttpClientAdapter {
  final bool failPoints;
  final bool failDistribution;

  _AssignmentsTestAdapter({
    this.failPoints = false,
    this.failDistribution = false,
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final isPoints = options.path.endsWith('/puntos');
    final isDistribution = options.path.endsWith(
      '/distribucion-recolectores',
    );
    final failed = (isPoints && failPoints) ||
        (isDistribution && failDistribution);
    final statusCode = failed ? 403 : 200;
    final body = failed
        ? {'msg': 'Campaña finalizada'}
        : isPoints
        ? {
            'campanaId': 'campaign-1',
            'puntos': [
              {
                '_id': 'point-1',
                'id': 'point-1',
                'edificio': '16 - Ingeniería',
                'piso': '2',
                'aula': '203',
                'estado': 'activo',
              },
            ],
          }
        : isDistribution
        ? {
            'campanaId': 'campaign-1',
            'numeroRecolectores': 1,
            'recolectoresActivos': 1,
            'recolectoresAsignados': 1,
            'puntos': [
              {
                'id': 'point-1',
                'nombrePunto': '16 - Ingeniería / Piso 2 / Aula 203',
                'responsableRecolector': {
                  '_id': 'collector-1',
                  'nombre': 'Ana',
                  'apellido': 'Pérez',
                },
                'recolectores': [
                  {
                    '_id': 'collector-1',
                    'nombre': 'Ana',
                    'apellido': 'Pérez',
                    'rolPunto': 'principal',
                  },
                ],
              },
            ],
            'historialAsignaciones': [],
          }
        : {'items': <dynamic>[], 'total': 0};
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
