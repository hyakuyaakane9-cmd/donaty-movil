import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';

void main() {
  test(
    'loads delivery photos from donor history and donation detail routes',
    () async {
      final paths = <String>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              paths.add('${options.method} ${options.path}');
              final donation = {
                '_id': 'donation-1',
                'nombreBien': 'Kit escolar',
                'estado': 'entregada',
                'entregas': [
                  {'imagenUrl': '/uploads/delivery.jpg'},
                ],
                'evidencias': [
                  {
                    'etapa': 'finalizacion',
                    'imagenUrl': '/uploads/delivery.jpg',
                  },
                ],
              };
              final body = options.path == '/api/donacion/mis'
                  ? {
                      'donaciones': [donation],
                    }
                  : {'donacion': donation};
              handler.resolve(Response(requestOptions: options, data: body));
            },
          ),
        );
      final source = DonationRemoteDataSource(dio);

      final history = await source.getMyDonations();
      final detail = await source.getDonationById('donation-1');

      expect(paths, ['GET /api/donacion/mis', 'GET /api/donacion/donation-1']);
      expect(history.single.deliveryEvidenceUrls, ['/uploads/delivery.jpg']);
      expect(detail.deliveryEvidenceUrls, ['/uploads/delivery.jpg']);
    },
  );
}
