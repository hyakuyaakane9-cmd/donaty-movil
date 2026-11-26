import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/campaign_admin/data/datasources/campaign_admin_remote_datasource.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/collection_point_editor_dialog.dart';

void main() {
  test(
    'campaign creation with a secondary collector saves campaign then point',
    () async {
      final adapter = _CampaignCreationAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      final result = await CampaignAdminRemoteDataSource(dio).createCampaign(
        const CampaignInput(
          nombre: 'Campaña de prueba',
          numeroRecolectores: 2,
          diasAtencion: [1],
          horaInicio: '08:00',
          horaFin: '12:00',
        ),
      );

      expect(result.campaign.id, 'campaign-1');
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.path, CampaignAdminEndpoints.create);
      final campaignForm = adapter.requests.single.data;
      expect(campaignForm, isA<FormData>());
      final campaignFields = {
        for (final field in (campaignForm! as FormData).fields)
          field.key: field.value,
      };
      expect(campaignFields, {
        'nombre': 'Campaña de prueba',
        'descripcion': '',
        'numeroRecolectores': '2',
        'metaDonaciones': '',
        'fechaInicio': '',
        'fechaFin': '',
        'periodoAcademico': '',
        'diasAtencion': '[1]',
        'horaInicio': '08:00',
        'horaFin': '12:00',
        'ubicacion': '',
        'activa': 'false',
      });

      final pointDraft = CollectionPointDraft(
        edificioId: 16,
        nombreEdificio: 'Facultad de Ingeniería',
        edificio: '16 - Facultad de Ingeniería',
        piso: '2',
        aula: '203',
        horariosAtencion: const [
          CollectionPointSchedule(
            dayOfWeek: 1,
            startTime: '08:00',
            endTime: '12:00',
          ),
        ],
        principalCollectorId: 'collector-primary',
        secondaryCollectorIds: const ['collector-secondary'],
      );
      final pointResponse = await dio.post(
        CampaignAdminEndpoints.collectionPoints(result.campaign.id),
        data: collectionPointPayload(pointDraft),
      );

      expect(pointResponse.statusCode, 201);
      expect(adapter.requests, hasLength(2));
      expect(
        adapter.requests.last.path,
        CampaignAdminEndpoints.collectionPoints('campaign-1'),
      );
      expect(adapter.requests.last.data, {
        'edificioId': 16,
        'nombreEdificio': 'Facultad de Ingeniería',
        'edificio': '16 - Facultad de Ingeniería',
        'piso': '2',
        'aula': '203',
        'horariosAtencion': [
          {'diaSemana': 1, 'horaInicio': '08:00', 'horaFin': '12:00'},
        ],
        'responsableRecolector': 'collector-primary',
        'recolectoresSecundarios': ['collector-secondary'],
        'estado': 'activo',
      });
    },
  );

  test(
    'campaign create reports the response-shape error if campana is absent',
    () async {
      final adapter = _CampaignCreationAdapter(
        campaignResponse: {'msg': 'Campaña creada'},
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      await expectLater(
        CampaignAdminRemoteDataSource(
          dio,
        ).createCampaign(const CampaignInput(nombre: 'Campaña de prueba')),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('no incluyó una campaña en el campo "campana"'),
          ),
        ),
      );
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.path, CampaignAdminEndpoints.create);
    },
  );

  test(
    'campaign create reports when the selected image cannot be read',
    () async {
      final tempDirectory = await Directory.systemTemp.createTemp(
        'campaign-image-test-',
      );
      addTearDown(() => tempDirectory.delete(recursive: true));

      final adapter = _CampaignCreationAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));

      await expectLater(
        CampaignAdminRemoteDataSource(dio).createCampaign(
          CampaignInput(
            nombre: 'Campaña de prueba',
            imagePath: '${tempDirectory.path}/missing.jpg',
          ),
        ),
        throwsA(
          isA<Failure>().having(
            (failure) => failure.message,
            'message',
            contains('No se pudo leer la imagen seleccionada'),
          ),
        ),
      );
      expect(adapter.requests, isEmpty);
    },
  );
}

class _CapturedRequest {
  final String path;
  final Object? data;

  const _CapturedRequest(this.path, this.data);
}

class _CampaignCreationAdapter implements HttpClientAdapter {
  final dynamic campaignResponse;
  final List<_CapturedRequest> requests = [];

  _CampaignCreationAdapter({
    this.campaignResponse = const {
      'msg': 'Campaña creada',
      'campana': {'_id': 'campaign-1', 'nombre': 'Campaña de prueba'},
    },
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    dynamic response;
    if (options.path == CampaignAdminEndpoints.create) {
      requests.add(_CapturedRequest(options.path, options.data));
      response = campaignResponse;
    } else {
      final data = options.data;
      requests.add(
        _CapturedRequest(
          options.path,
          data is Map ? Map<String, dynamic>.from(data) : data,
        ),
      );
      response = {
        'msg': 'Punto creado',
        'punto': {'_id': 'point-1'},
      };
    }

    return ResponseBody.fromString(
      jsonEncode(response),
      options.path == CampaignAdminEndpoints.create ? 200 : 201,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
