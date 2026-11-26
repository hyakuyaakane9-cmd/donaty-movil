import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/admin_history/data/datasources/admin_history_remote_datasource.dart';

void main() {
  test(
    'loads matching collector donations from every paginated page',
    () async {
      final adapter = _CollectorHistoryAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      final donations = await AdminHistoryRemoteDataSource(dio)
          .getCollectorCampaignDonations(
            collectorId: 'collector-1',
            campaignId: 'campaign-1',
          );

      expect(adapter.pages, [1, 2]);
      expect(donations, hasLength(2));
      expect(donations.map((donation) => donation['codigo']), [
        'DON-001',
        'DON-003',
      ]);
    },
  );
}

class _CollectorHistoryAdapter implements HttpClientAdapter {
  final List<int> pages = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final page = int.parse(options.queryParameters['page'].toString());
    pages.add(page);
    final items = page == 1
        ? [
            {
              '_id': 'donation-1',
              'codigo': 'DON-001',
              'campana': {'_id': 'campaign-1'},
            },
            {
              '_id': 'donation-2',
              'codigo': 'DON-002',
              'campana': {'_id': 'campaign-2'},
            },
          ]
        : [
            {
              '_id': 'donation-3',
              'codigo': 'DON-003',
              'campana': {'_id': 'campaign-1'},
            },
          ];
    return ResponseBody.fromString(
      jsonEncode({
        'recolector': {'_id': 'collector-1'},
        'donaciones': {
          'items': items,
          'page': page,
          'totalPages': 2,
          'total': 3,
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
