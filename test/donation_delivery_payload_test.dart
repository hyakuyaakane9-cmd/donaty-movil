import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

void main() {
  final datasource = DonationRemoteDataSource(Dio());

  DonationInput donorInput({
    String? method,
    String? pointId,
    String alternativeAddress = '',
    String references = '',
  }) {
    return DonationInput(
      campanaId: 'campaign-1',
      categoriaId: 'category-1',
      categoria: 'Ropa',
      descripcion: 'Descripción',
      nombreBien: 'Abrigo',
      cantidad: 1,
      direccionEntrega: '',
      telefonoContacto: '',
      telefonoDesdePerfil: true,
      metodoEntrega: method,
      puntoRecoleccionId: pointId,
      direccionAlternativa: alternativeAddress,
      referenciasEntrega: references,
      locationLatitude: -0.21,
      locationLongitude: -78.48,
    );
  }

  group('Automatic donor assignment request', () {
    test('preserves the administrator question key in donation metadata', () {
      const key = 'pregunta_1793833217084789';
      final fields = datasource.donationFormFields(
        DonationInput(
          campanaId: 'campaign-1',
          categoriaId: 'category-1',
          categoria: 'Ropa',
          descripcion: 'Descripción',
          nombreBien: 'Abrigo',
          cantidad: 1,
          direccionEntrega: '',
          telefonoContacto: '',
          customFields: const {key: 'lana'},
          telefonoDesdePerfil: true,
        ),
      );
      final metadata = jsonDecode(fields['metadata'] as String) as Map;

      expect(metadata['campos'], {key: 'lana'});
    });

    test(
      'sends campaign and donation data without manual assignment fields',
      () {
        final fields = datasource.donationFormFields(
          donorInput(
            method: 'punto_recoleccion',
            pointId: 'must-not-be-sent',
            alternativeAddress: 'must-not-be-sent',
            references: 'must-not-be-sent',
          ),
        );

        expect(fields['campana'], 'campaign-1');
        expect(fields['nombreBien'], 'Abrigo');
        expect(fields['cantidad'], 1);
        expect(fields['metodoEntrega'], 'punto_recoleccion');
        expect(fields.containsKey('puntoRecoleccionId'), isFalse);
        expect(fields.containsKey('recolectorId'), isFalse);
        expect(fields.containsKey('direccionAlternativa'), isFalse);
        expect(fields.containsKey('referenciasEntrega'), isFalse);
        expect(fields.containsKey('direccionEntrega'), isFalse);
        expect(fields.containsKey('telefonoContacto'), isFalse);
        expect(fields.containsKey('ubicacionRecoleccion'), isFalse);
      },
    );

    test(
      'returns only the assignment included in the backend response',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.resolve(
                Response(
                  requestOptions: options,
                  data: {
                    'message': 'Donación registrada',
                    'data': {
                      'donacion': {'_id': 'donation-1', 'estado': 'asignada'},
                      'puntoRecoleccion': {
                        '_id': 'point-1',
                        'nombre': 'Punto de recepción',
                        'direccion': 'Edificio 16',
                        'referenciasLugar': 'Junto a recepción',
                      },
                      'recolectorResponsable': {
                        '_id': 'collector-1',
                        'nombre': 'Ana',
                        'apellido': 'Paz',
                        'telefono': '0999999999',
                      },
                    },
                  },
                ),
              );
            },
          ),
        );

        try {
          final result = await DonationRemoteDataSource(
            dio,
          ).createDonation(donorInput());

          expect(result.donation?.id, 'donation-1');
          expect(result.donation?.puntoRecoleccionNombre, 'Punto de recepción');
          expect(result.donation?.puntoRecoleccionDireccion, 'Edificio 16');
          expect(
            result.donation?.puntoRecoleccionReferencias,
            'Junto a recepción',
          );
          expect(result.donation?.recolectorNombre, 'Ana Paz');
          expect(result.donation?.recolectorTelefono, '0999999999');
        } finally {
          dio.close(force: true);
        }
      },
    );

    test('parses the nested assignment returned by the backend', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'message': 'Donación registrada',
                  'data': {
                    'donacion': {'_id': 'donation-2', 'estado': 'asignada'},
                    'asignacion': {
                      'puntoRecoleccion': {
                        '_id': 'point-2',
                        'nombre': 'Punto norte',
                      },
                      'recolector': {
                        '_id': 'collector-2',
                        'nombre': 'Eva',
                        'apellido': 'Luz',
                      },
                    },
                  },
                },
              ),
            );
          },
        ),
      );

      try {
        final result = await DonationRemoteDataSource(
          dio,
        ).createDonation(donorInput());

        expect(result.donation?.puntoRecoleccionNombre, 'Punto norte');
        expect(result.donation?.recolectorNombre, 'Eva Luz');
      } finally {
        dio.close(force: true);
      }
    });

    test('external collector donation keeps its existing contact fields', () {
      final fields = datasource.donationFormFields(
        const DonationInput(
          campanaId: 'campaign-1',
          categoriaId: 'category-1',
          categoria: 'Ropa',
          descripcion: 'Descripción',
          nombreBien: 'Abrigo',
          cantidad: 1,
          direccionEntrega: 'Ubicación registrada',
          telefonoContacto: '0999999999',
        ),
      );

      expect(fields['direccionEntrega'], 'Ubicación registrada');
      expect(fields['telefonoContacto'], '0999999999');
      expect(fields.containsKey('metodoEntrega'), isFalse);
    });

    test(
      'external registration preserves donor fields and reports server errors',
      () async {
        final requests = <RequestOptions>[];
        final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              requests.add(options);
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 201,
                  data: {'message': 'Donación registrada'},
                ),
              );
            },
          ),
        );

        try {
          await DonationRemoteDataSource(dio).registerExternalDonation(
            donor: const ExternalDonorInput(
              nombre: 'María',
              apellido: 'Paz',
              telefono: '0999999999',
            ),
            donation: const DonationInput(
              campanaId: 'campaign-1',
              categoriaId: 'category-1',
              categoria: 'Juguetes',
              descripcion: 'Muñeca',
              nombreBien: 'Barbie',
              cantidad: 6,
              direccionEntrega: 'Quito',
              telefonoContacto: '0999999999',
              omitirDireccionEntrega: true,
              puntoRecoleccionId: 'point-a',
              locationLatitude: -0.21,
              locationLongitude: -78.48,
              locationSource: 'gps_real',
            ),
          );

          expect(requests.single.method, 'POST');
          expect(
            requests.single.path,
            '/api/donacion/registrar-por-recolector',
          );
          final form = requests.single.data as FormData;
          final fields = Map.fromEntries(form.fields);
          final externalDonor =
              jsonDecode(fields['donanteExterno']!) as Map<String, dynamic>;
          expect(externalDonor, {
            'nombre': 'María',
            'apellido': 'Paz',
            'telefono': '0999999999',
          });
          expect(externalDonor.containsKey('direccion'), isFalse);
          expect(fields['tipo'], 'fisica');
          expect(fields['campana'], 'campaign-1');
          expect(fields['categoria'], 'category-1');
          expect(fields.containsKey('nombre'), isFalse);
          expect(fields.containsKey('telefono'), isFalse);
          expect(fields['nombreBien'], 'Barbie');
          expect(fields['cantidad'], '6');
          expect(fields['puntoRecoleccionId'], 'point-a');
          expect(fields.containsKey('direccionEntrega'), isFalse);
          expect(jsonDecode(fields['ubicacionRecoleccion']!), {
            'latitude': -0.21,
            'longitude': -78.48,
            'source': 'gps_real',
            'isSimulated': false,
          });
        } finally {
          dio.close(force: true);
        }

        final failingDio = Dio(BaseOptions(baseUrl: 'https://test.example'));
        failingDio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) => handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 500,
                  data: {'msg': 'Registro temporalmente no disponible'},
                ),
              ),
            ),
          ),
        );
        try {
          await expectLater(
            DonationRemoteDataSource(failingDio).registerExternalDonation(
              donor: const ExternalDonorInput(
                nombre: 'María',
                apellido: 'Paz',
                telefono: '0999999999',
              ),
              donation: const DonationInput(
                campanaId: 'campaign-1',
                categoriaId: 'category-1',
                categoria: 'Juguetes',
                descripcion: 'Muñeca',
                nombreBien: 'Barbie',
                cantidad: 6,
                direccionEntrega: 'Quito',
                telefonoContacto: '0999999999',
              ),
            ),
            throwsA(
              isA<Failure>().having(
                (failure) => failure.message,
                'message',
                contains('Registro temporalmente no disponible'),
              ),
            ),
          );
        } finally {
          failingDio.close(force: true);
        }
      },
    );
  });

  test(
    'donation detail retains current and historical responsible collectors',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'donacion': {
                  '_id': 'donation-1',
                  'tipo': 'fisica',
                  'nombreBien': 'Barbie',
                  'categoria': 'Juguetes',
                  'estado': 'Clasificada',
                },
                'responsableVigente': {
                  '_id': 'collector-current',
                  'nombre': 'Carlos',
                  'apellido': 'Paz',
                },
                'historialEstados': [
                  {
                    'estado': 'Clasificada',
                    'fecha': '2025-01-02T10:00:00.000Z',
                    'responsableDetalle': {
                      '_id': 'collector-classifier',
                      'nombre': 'Ana',
                      'apellido': 'Luz',
                      'rol': 'recolector',
                    },
                  },
                ],
                'historialRecolectores': [
                  {
                    'recolectorAnterior': {
                      '_id': 'collector-old',
                      'nombre': 'Antonia',
                      'apellido': 'Pérez',
                    },
                    'recolectorNuevo': {
                      '_id': 'collector-current',
                      'nombre': 'Carlos',
                      'apellido': 'Paz',
                    },
                    'puntoRecoleccionAnterior': 'point-a',
                    'puntoRecoleccionNuevo': 'point-b',
                    'estado': 'Clasificada',
                    'fecha': '2025-01-02T10:00:00.000Z',
                    'motivo': 'Cambio de responsable',
                  },
                ],
              },
            ),
          ),
        ),
      );

      try {
        final donation = await DonationRemoteDataSource(
          dio,
        ).getDonationById('donation-1');

        expect(donation.recolectorId, 'collector-current');
        expect(donation.recolectorNombre, 'Carlos Paz');
        expect(donation.statusHistory.single.responsibleName, 'Ana Luz');
        expect(donation.statusHistory.single.responsibleRole, 'recolector');
        expect(
          donation.collectorHistory.single.previousCollectorName,
          'Antonia Pérez',
        );
        expect(donation.collectorHistory.single.newCollectorName, 'Carlos Paz');
        expect(donation.collectorHistory.single.previousPointId, 'point-a');
        expect(donation.collectorHistory.single.newPointId, 'point-b');
      } finally {
        dio.close(force: true);
      }
    },
  );
}
