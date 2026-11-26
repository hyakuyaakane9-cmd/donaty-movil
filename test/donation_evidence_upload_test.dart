import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';

void main() {
  test('collection and return transitions require contract evidence', () async {
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(
            Response(requestOptions: options, data: {'message': 'ok'}),
          );
        },
      ),
    );

    try {
      final source = DonationRemoteDataSource(dio);
      await expectLater(
        source.collectDonation('donation-1'),
        throwsA(isA<Failure>()),
      );
      await expectLater(
        source.collectDonation(
          'donation-1',
          evidencePaths: const ['one.jpg', 'two.jpg', 'three.jpg'],
          idempotencyKey: 'too-many',
        ),
        throwsA(isA<Failure>()),
      );
      await expectLater(
        source.returnDonation('donation-1', 'No fue posible entregar'),
        throwsA(isA<Failure>()),
      );
      await expectLater(
        source.confirmReturn('donation-1'),
        throwsA(isA<Failure>()),
      );

      expect(requests, isEmpty);
    } finally {
      dio.close(force: true);
    }
  });

  test(
    'uploads evidence with the stage for each collector transition',
    () async {
      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'donaty-evidence-test-',
      );
      final imagePath = '${temporaryDirectory.path}/evidence.png';
      final secondImagePath = '${temporaryDirectory.path}/evidence-2.png';
      await File(imagePath).writeAsBytes([1, 2, 3]);
      await File(secondImagePath).writeAsBytes([4, 5, 6]);

      final requests = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response(requestOptions: options, data: {'message': 'ok'}),
            );
          },
        ),
      );

      try {
        final source = DonationRemoteDataSource(dio);
        await source.collectDonation(
          'donation-1',
          evidencePaths: [imagePath, secondImagePath],
          idempotencyKey: 'reception-key',
        );
        await source.deliverDonation(
          'donation-1',
          evidencePaths: [imagePath],
          idempotencyKey: 'completion-key',
          deliveryDetails: const {
            'nombresReceptor': 'Ana',
            'apellidosReceptor': 'Paz',
            'telefonoReceptor': '0999999999',
            'cargoReceptor': 'Administradora',
            'descripcionBienes': 'Dos cajas de ropa',
          },
        );
        await source.returnDonation(
          'donation-1',
          'No fue posible entregar',
          evidencePaths: [imagePath],
          idempotencyKey: 'return-key',
        );
        await source.confirmReturn(
          'donation-1',
          evidencePaths: [imagePath],
          idempotencyKey: 'return-confirmation-key',
        );

        expect(requests, hasLength(4));
        final receptionForm = requests[0].data as FormData;
        expect(
          receptionForm.fields.any(
            (field) => field.key == 'etapa' && field.value == 'recepcion',
          ),
          isTrue,
        );
        expect(receptionForm.files, hasLength(2));
        expect(
          receptionForm.files.map((file) => file.key),
          everyElement('evidencias'),
        );
        expect(requests[0].headers['Idempotency-Key'], 'reception-key');

        final deliveryForm = requests[1].data as FormData;
        expect(
          deliveryForm.fields.map((field) => field.key),
          containsAll([
            'nombresReceptor',
            'apellidosReceptor',
            'telefonoReceptor',
            'cargoReceptor',
            'descripcionBienes',
            'idempotencyKey',
          ]),
        );
        expect(deliveryForm.files, hasLength(1));
        expect(deliveryForm.files.single.key, 'imagen');
        expect(requests[1].headers['Idempotency-Key'], 'completion-key');

        final expected = [
          ('devolucion', 'return-key'),
          ('devolucion', 'return-confirmation-key'),
        ];
        for (var index = 0; index < expected.length; index++) {
          final request = requests[index + 2];
          final form = request.data as FormData;
          expect(
            form.fields.any(
              (field) =>
                  field.key == 'etapa' && field.value == expected[index].$1,
            ),
            isTrue,
          );
          expect(form.files, hasLength(1));
          expect(form.files.single.key, 'evidencias');
          expect(request.headers['Idempotency-Key'], expected[index].$2);
        }

        final returnForm = requests[2].data as FormData;
        expect(
          returnForm.fields.any(
            (field) =>
                field.key == 'motivoDevolucion' &&
                field.value == 'No fue posible entregar',
          ),
          isTrue,
        );
      } finally {
        dio.close(force: true);
        await temporaryDirectory.delete(recursive: true);
      }
    },
  );

  test(
    'classification sends the selected category using the backend contract',
    () async {
      final requests = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response(requestOptions: options, data: {'msg': 'ok'}),
            );
          },
        ),
      );

      try {
        await DonationRemoteDataSource(dio).classifyDonation(
          'donation-1',
          products: const [
            ClassifiedProduct(
              category: 'Enlatados',
              product: 'Atún',
              itemName: 'Atún en agua',
              quantity: 10,
            ),
          ],
        );

        expect(requests.single.method, 'PATCH');
        expect(requests.single.path, '/api/donacion/donation-1/clasificar');
        expect(requests.single.data, {'nombre': 'Enlatados'});
      } finally {
        dio.close(force: true);
      }
    },
  );
}
