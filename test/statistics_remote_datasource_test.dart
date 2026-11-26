import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/statistics/data/datasources/statistics_remote_datasource.dart';

void main() {
  test('statistics requests use the backend /api admin routes', () async {
    final adapter = _StatisticsAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    final dataSource = StatisticsRemoteDataSource(dio);

    await dataSource.getGeneral('all');
    await dataSource.getCampaign('campaign-id', '30d');

    expect(adapter.paths, [
      '/api/admin/dashboard',
      '/api/admin/dashboard/campaign/campaign-id',
    ]);
  });
}

class _StatisticsAdapter implements HttpClientAdapter {
  final List<String> paths = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    final body = options.path.endsWith('/campaign/campaign-id')
        ? {
            'campaign': {
              '_id': 'campaign-id',
              'nombre': 'Campaña real',
              'totalDonaciones': 105,
              'metaDonaciones': 100,
            },
            'totals': {'total': 105},
          }
        : {
            'totals': {'total': 105},
            'byState': [
              {'label': 'entregada', 'total': 70},
            ],
            'byCategory': [
              {'label': 'Alimentos', 'total': 105},
            ],
            'campaigns': [
              {
                '_id': 'campaign-id',
                'nombre': 'Campaña real',
                'totalDonaciones': 105,
                'metaDonaciones': 100,
              },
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
