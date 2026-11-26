import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaigns/data/datasources/campaign_remote_datasource.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_input.dart';

void main() {
  test('loads point classifications by campaign and point id', () async {
    final adapter = _CampaignAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));

    final classifications = await CampaignRemoteDataSource(
      dio,
    ).getCampaignClassifications(campaignId: 'campaign-1', pointId: 'point-1');

    expect(adapter.paths.single, '/api/campanas/campaign-1/clasificaciones');
    expect(adapter.queryParameters.single, {'puntoId': 'point-1'});
    expect(classifications.single.id, 'classification-1');
    expect(classifications.single.name, 'Peluches');
    expect(classifications.single.total, 7);
  });

  test(
    'omits point id when classifications should infer the collector point',
    () async {
      final adapter = _CampaignAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      await CampaignRemoteDataSource(
        dio,
      ).getCampaignClassifications(campaignId: 'campaign-1');

      expect(adapter.queryParameters.single, isEmpty);
    },
  );

  test(
    'loads collector delivery eligibility from its status endpoint',
    () async {
      final adapter = _CampaignAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      final readiness = await CampaignRemoteDataSource(
        dio,
      ).getCampaignDeliveryReadiness('campaign-1');

      expect(
        adapter.paths.single,
        '/api/campanas/campaign-1/entrega-general/estado',
      );
      expect(readiness.eligible, isTrue);
      expect(readiness.isPrincipal, isTrue);
      expect(readiness.campaignFinished, isTrue);
      expect(readiness.allDonationsInDelivery, isTrue);
      expect(readiness.deliveryRegistered, isFalse);
    },
  );

  test('registers campaign delivery using the backend JSON contract', () async {
    final adapter = _CampaignAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));

    final delivery = await CampaignRemoteDataSource(dio)
        .registerCampaignDelivery(
          'campaign-1',
          CampaignDeliveryInput(
            receiverName: 'Ana Paz',
            receiverIdentification: '1712345678',
            institution: 'Fundación de prueba',
            date: DateTime.parse('2026-11-08T15:30:00-05:00'),
            observation: 'Entrega completada.',
          ),
        );

    expect(adapter.paths.single, '/api/campanas/campaign-1/entrega');
    expect(adapter.methods.single, 'POST');
    expect(adapter.bodies.single, {
      'recibeNombre': 'Ana Paz',
      'recibeIdentificacion': '1712345678',
      'recibeInstitucion': 'Fundación de prueba',
      'fecha': '2026-11-08T20:30:00.000Z',
      'observacion': 'Entrega completada.',
    });
    expect(delivery.registered, isTrue);
    expect(delivery.tables.single.classification, 'Peluches');
    expect(delivery.tables.single.rows, hasLength(2));
    expect(delivery.tables.single.total, 7);
  });

  test('treats a 404 delivery lookup as not registered', () async {
    final adapter = _CampaignAdapter(deliveryNotFound: true);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));

    final delivery = await CampaignRemoteDataSource(
      dio,
    ).getCampaignDelivery('campaign-1');

    expect(delivery, isNull);
    expect(adapter.paths.single, '/api/campanas/campaign-1/entrega');
  });

  test('loads the saved delivery tables from the GET endpoint', () async {
    final adapter = _CampaignAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));

    final delivery = await CampaignRemoteDataSource(
      dio,
    ).getCampaignDelivery('campaign-1');

    expect(delivery?.registered, isTrue);
    expect(delivery?.tables.single.rows, hasLength(2));
    expect(delivery?.tables.single.total, 7);
  });
}

class _CampaignAdapter implements HttpClientAdapter {
  final List<String> paths = [];
  final List<String> methods = [];
  final List<Map<String, dynamic>> bodies = [];
  final List<Map<String, dynamic>> queryParameters = [];
  final bool deliveryNotFound;

  _CampaignAdapter({this.deliveryNotFound = false});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    methods.add(options.method);
    queryParameters.add(Map<String, dynamic>.from(options.queryParameters));
    if (options.data is Map<String, dynamic>) {
      bodies.add(Map<String, dynamic>.from(options.data as Map));
    }

    if (deliveryNotFound && options.method == 'GET') {
      return ResponseBody.fromString(
        jsonEncode({'mensaje': 'No existe la entrega'}),
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    final savedDelivery = {
      'entrega': {
        '_id': 'delivery-1',
        'recibeNombre': 'Ana Paz',
        'recibeIdentificacion': '1712345678',
        'recibeInstitucion': 'Fundación de prueba',
        'fecha': '2026-11-08',
        'observacion': 'Entrega completada.',
        'entregadoPor': 'Recolector principal',
      },
      'campana': {'_id': 'campaign-1'},
      'tablas': [
        {
          'clasificacion': 'Peluches',
          'filas': [
            {'producto': 'Oso de peluche', 'cantidad': 3},
            {'producto': 'Oso de peluche', 'cantidad': 4},
          ],
          'total': 7,
        },
      ],
    };
    final body =
        options.method == 'GET' && options.path.endsWith('/clasificaciones')
        ? [
            {'id': 'classification-1', 'nombre': 'Peluches', 'total': 7},
          ]
        : options.method == 'GET' &&
              options.path.endsWith('/entrega-general/estado')
        ? {
            'campanaId': 'campaign-1',
            'puedeRegistrarEntrega': true,
            'esRecolectorPrincipal': true,
            'campanaFinalizada': true,
            'todasEnEntrega': true,
            'totalDonaciones': 2,
            'donacionesPendientes': 0,
            'entregaRegistrada': false,
            'motivos': [],
          }
        : options.method == 'POST'
        ? {'msg': 'Entrega registrada', 'entregaGeneral': savedDelivery}
        : savedDelivery;
    return ResponseBody.fromString(
      jsonEncode(body),
      options.method == 'POST' ? 201 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
