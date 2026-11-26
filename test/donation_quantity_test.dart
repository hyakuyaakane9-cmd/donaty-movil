import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_category_remote_datasource.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/presentation/utils/donation_quantity_validation.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_default_fields.dart';

void main() {
  group('Donation quantity validation', () {
    test(
      'accepts a positive integer up to the configured category maximum',
      () {
        expect(validateDonationQuantity('1', maximum: 6), isNull);
        expect(validateDonationQuantity('6', maximum: 6), isNull);
      },
    );

    test('rejects invalid quantities and reports the category maximum', () {
      expect(validateDonationQuantity(''), isNotNull);
      expect(validateDonationQuantity('0'), isNotNull);
      expect(validateDonationQuantity('-1'), isNotNull);
      expect(validateDonationQuantity('2.5'), isNotNull);
      expect(
        validateDonationQuantity('7', maximum: 6),
        'Has alcanzado el máximo de 6 productos permitidos por donación. '
        'Para registrar los productos restantes, crea una nueva donación.',
      );
    });
  });

  test('category datasource reads and sends its own unit maximum', () async {
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final responseData = options.method == 'GET'
              ? {
                  'categorias': [
                    {
                      '_id': 'category-1',
                      'nombre': 'Juguetes',
                      'maxUnidadesPorDonacion': 6,
                    },
                    {'_id': 'category-2', 'nombre': 'Libros'},
                  ],
                }
              : {
                  'categoria': {
                    '_id': 'category-1',
                    'nombre': 'Juguetes',
                    'maxUnidadesPorDonacion': 6,
                  },
                };
          handler.resolve(
            Response(requestOptions: options, data: responseData),
          );
        },
      ),
    );

    try {
      final source = DonationCategoryRemoteDataSource(dio);
      final categories = await source.getCampaignCategories('campaign-1');
      expect(categories.first.maxUnitsPerDonation, 6);
      expect(categories.last.maxUnitsPerDonation, isNull);

      await source.createCategory(
        campaignId: 'campaign-1',
        name: 'Juguetes',
        description: '',
        formTitle: 'Juguetes',
        formDescription: '',
        iconKey: '',
        maxUnitsPerDonation: 6,
        fields: const [],
      );
      final requestBody = requests.last.data as Map<String, dynamic>;
      expect(requestBody['maxUnidadesPorDonacion'], 6);
      expect(requests.last.path, '/api/campanas/campaign-1/categorias');

      await source.updateCategory(
        id: 'category-1',
        name: 'Juguetes',
        description: '',
        formTitle: 'Juguetes',
        formDescription: '',
        iconKey: '',
        maxUnitsPerDonation: null,
        fields: const [],
      );
      final updateBody = requests.last.data as Map<String, dynamic>;
      expect(updateBody, containsPair('maxUnidadesPorDonacion', null));
      expect(requests.last.path, '/api/categorias/category-1');
    } finally {
      dio.close(force: true);
    }
  });

  test('category datasource rejects an invalid configured maximum', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'categorias': [
                  {
                    '_id': 'category-1',
                    'nombre': 'Juguetes',
                    'maxUnidadesPorDonacion': 1.5,
                  },
                ],
              },
            ),
          );
        },
      ),
    );

    try {
      await expectLater(
        DonationCategoryRemoteDataSource(
          dio,
        ).getCampaignCategories('campaign-1'),
        throwsA(isA<Failure>()),
      );
    } finally {
      dio.close(force: true);
    }
  });

  test(
    'donation datasource sends the entered quantity as its own field',
    () async {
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
        await DonationRemoteDataSource(dio).createDonation(
          const DonationInput(
            campanaId: 'campaign-1',
            categoriaId: 'category-1',
            categoria: 'Juguetes',
            descripcion: '',
            nombreBien: 'Muñeco',
            cantidad: 6,
            direccionEntrega: '',
            telefonoContacto: '',
          ),
        );

        final form = requests.single.data as FormData;
        expect(
          form.fields.any(
            (field) => field.key == 'cantidad' && field.value == '6',
          ),
          isTrue,
        );
        final metadataEntry = form.fields.singleWhere(
          (field) => field.key == 'metadata',
        );
        expect(metadataEntry.value, contains('"cantidad":6'));
      } finally {
        dio.close(force: true);
      }
    },
  );

  testWidgets('shared default field preserves the read-only lock state', (
    tester,
  ) async {
    final controller = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              DonationDefaultTextField(
                label: 'Nombre del bien',
                icon: Icons.inventory_2_outlined,
                controller: controller,
              ),
              const DonationDefaultTextField(
                label: 'Nombre del bien',
                icon: Icons.inventory_2_outlined,
                value: 'Muñeco',
                readOnly: true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('Muñeco'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    controller.dispose();
  });
}
