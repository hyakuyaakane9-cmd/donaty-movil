import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';

void main() {
  test(
    'reuses classification id in the campaign classification endpoint',
    () async {
      final adapter = _ClassificationAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      await DonationRemoteDataSource(dio).classifyDonation(
        'donation-1',
        products: const [
          ClassifiedProduct(
            classificationId: 'classification-1',
            category: 'Peluches',
            product: 'Oso',
            itemName: 'Oso de peluche',
            quantity: 3,
          ),
        ],
      );

      expect(adapter.path, '/api/donacion/donation-1/clasificar');
      expect(adapter.payload, {'clasificacionId': 'classification-1'});
    },
  );

  test(
    'sends a new classification name when there is no existing id',
    () async {
      final adapter = _ClassificationAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      await DonationRemoteDataSource(dio).classifyDonation(
        'donation-2',
        products: const [
          ClassifiedProduct(
            category: 'Peluches',
            product: 'Muñeca',
            itemName: 'Muñeca de trapo',
            quantity: 1,
          ),
        ],
      );

      expect(adapter.path, '/api/donacion/donation-2/clasificar');
      expect(adapter.payload, {'nombre': 'Peluches'});
    },
  );
}

class _ClassificationAdapter implements HttpClientAdapter {
  String? path;
  Map<String, dynamic>? payload;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    path = options.path;
    payload = Map<String, dynamic>.from(options.data as Map);
    return ResponseBody.fromString(
      jsonEncode({'msg': 'Clasificación guardada'}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
