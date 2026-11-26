import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaigns/data/datasources/campaign_remote_datasource.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';

void main() {
  test('campaign history sends filters and only admin collector id', () async {
    final adapter = _CampaignHistoryAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    final dataSource = DonationRemoteDataSource(dio);

    await dataSource.getCampaignCollectorHistory(
      campaignId: 'campaign-1',
      query: 'Ana',
      periodoAcademico: '2026-I',
      estado: 'En entrega',
    );
    await dataSource.getCampaignCollectorHistory(
      campaignId: 'campaign-1',
      collectorId: 'collector-1',
    );

    expect(adapter.paths, [
      '/api/campanas/campaign-1/historial-recolector',
      '/api/campanas/campaign-1/historial-recolector',
    ]);
    expect(adapter.queries[0], {
      'q': 'Ana',
      'periodoAcademico': '2026-I',
      'estado': 'En entrega',
    });
    expect(adapter.queries[1], {'recolectorId': 'collector-1'});
  });

  test('general campaign history omits collector id for JWT users', () async {
    final adapter = _CampaignHistoryAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    final dataSource = CampaignRemoteDataSource(dio);

    final entries = await dataSource.getCampaignHistory(
      query: 'donación',
      periodoAcademico: '2026-I',
      campaignId: 'campaign-1',
      status: 'activa',
    );

    expect(adapter.paths.single, '/api/campanas/historial');
    expect(adapter.queries.single, {
      'q': 'donación',
      'periodoAcademico': '2026-I',
      'campanaId': 'campaign-1',
      'estado': 'activa',
    });
    expect(entries.single.periodoAcademico, isEmpty);
    expect(entries.single.totalGoods, isNull);
    expect(entries.single.totalGoodsLabel, 'No disponible');
  });

  test('general campaign history unwraps nested data wrappers', () async {
    final adapter = _CampaignHistoryAdapter(nestedData: true);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    final dataSource = CampaignRemoteDataSource(dio);

    final entries = await dataSource.getCampaignHistory();

    expect(entries, hasLength(1));
    expect(entries.single.name, 'Campaña');
  });
}

class _CampaignHistoryAdapter implements HttpClientAdapter {
  final List<String> paths = [];
  final List<Map<String, dynamic>> queries = [];
  final bool nestedData;

  _CampaignHistoryAdapter({this.nestedData = false});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    queries.add(Map<String, dynamic>.from(options.queryParameters));
    final body = options.path == '/api/campanas/historial'
        ? (nestedData
              ? {
                  'data': {
                    'campanas': [
                      {
                        '_id': 'campaign-1',
                        'nombre': 'Campaña',
                        'periodoAcademico': null,
                        'cantidadTotalBienes': null,
                      },
                    ],
                  },
                }
              : {
                  'campanas': [
                    {
                      '_id': 'campaign-1',
                      'nombre': 'Campaña',
                      'periodoAcademico': null,
                      'cantidadTotalBienes': null,
                    },
                  ],
                })
        : {
            'items': [
              {'_id': 'donation-1'},
            ],
          };
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
