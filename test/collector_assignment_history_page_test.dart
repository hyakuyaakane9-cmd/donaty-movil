import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/domain/repositories/campaign_admin_repository.dart';
import 'package:donaty_movil/features/campaign_admin/domain/usecases/campaign_admin_usecases.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/collector_campaigns_admin_page.dart';

void main() {
  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  late DioClient dioClient;

  setUp(() async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:8000');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
    await sl.reset();
    dioClient = DioClient(TokenStorage(const FlutterSecureStorage()))
      ..dio.httpClientAdapter = _AssignmentAdapter();
    sl
      ..registerSingleton<DioClient>(dioClient)
      ..registerSingleton<GetAdminCampaignsUseCase>(
        GetAdminCampaignsUseCase(
          _CampaignAdminRepository([
            AdminCampaign(
              id: 'campaign-1',
              nombre: 'Campaña real',
              createdAt: DateTime(2025, 1, 1),
            ),
          ]),
        ),
      );
  });

  tearDown(() async {
    await dioClient.dispose();
    await sl.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
  });

  testWidgets('shows assignment history columns and the real assignment time', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CollectorCampaignsAdminPage())),
    );
    await tester.pumpAndSettle();

    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.columns, hasLength(4));
    expect(table.border?.verticalInside.color, const Color(0xFFCBD5E1));
    expect(table.headingRowHeight, 76);
    expect(table.dataRowMaxHeight, 120);
    expect(
      table.columns.every(
        (column) => column.columnWidth is IntrinsicColumnWidth,
      ),
      isTrue,
    );
    expect(find.text('Nombre del recolector'), findsOneWidget);
    expect(find.text('Campaña'), findsOneWidget);
    expect(find.text('Fecha y hora de asignación'), findsOneWidget);
    expect(find.text('Acción'), findsOneWidget);
    expect(find.textContaining('Ana Recolectora'), findsOneWidget);
    expect(find.text('Campaña real'), findsOneWidget);
    expect(find.text('02/01/2026 03:04'), findsOneWidget);
    expect(find.text('Ver detalles'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Buscar recolector o campaña'), findsOneWidget);
  });

  testWidgets('search filters assignment rows and can be cleared', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CollectorCampaignsAdminPage())),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Campaña que no existe');
    await tester.pumpAndSettle();
    expect(find.text('Ver detalles'), findsNothing);
    expect(
      find.text('No hay asignaciones que coincidan con la búsqueda.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Limpiar búsqueda'));
    await tester.pumpAndSettle();
    expect(find.text('Ver detalles'), findsOneWidget);
  });

  testWidgets(
    'shows current collector names without inventing assignment dates when history is missing',
    (tester) async {
      dioClient.dio.httpClientAdapter = _AssignmentAdapter(
        includeAssignmentHistory: false,
      );

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: CollectorCampaignsAdminPage())),
      );
      await tester.pumpAndSettle();

      final table = tester.widget<DataTable>(find.byType(DataTable));
      expect(table.columns, hasLength(4));
      expect(find.text('Nombre del recolector'), findsOneWidget);
      expect(find.text('Fecha y hora de asignación'), findsOneWidget);
      expect(table.rows, hasLength(1));
      expect(find.text('No registrada'), findsOneWidget);
      expect(find.textContaining('Ana Recolectora'), findsOneWidget);
      expect(find.text('Ver detalles'), findsOneWidget);
      expect(
        find.textContaining('se muestran como “No registrada”'),
        findsOneWidget,
      );
      expect(find.textContaining('historialAsignaciones'), findsNothing);
    },
  );
}

class _CampaignAdminRepository implements CampaignAdminRepository {
  final List<AdminCampaign> campaigns;

  _CampaignAdminRepository(this.campaigns);

  @override
  Future<List<AdminCampaign>> getCampaigns() async => campaigns;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AssignmentAdapter implements HttpClientAdapter {
  final bool includeAssignmentHistory;

  _AssignmentAdapter({this.includeAssignmentHistory = true});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final response = <String, dynamic>{
      'puntos': [
        {
          'id': 'point-1',
          'responsableRecolector': {
            '_id': 'collector-1',
            'nombre': 'Ana',
            'apellido': 'Recolectora',
          },
          'recolectores': [],
        },
      ],
      if (includeAssignmentHistory)
        'historialAsignaciones': [
          {
            'recolector': {
              '_id': 'collector-1',
              'nombre': 'Ana',
              'apellido': 'Recolectora',
            },
            'puntoNuevo': 'point-1',
            'fecha': '2026-01-02T03:04:00',
          },
        ],
    };
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
