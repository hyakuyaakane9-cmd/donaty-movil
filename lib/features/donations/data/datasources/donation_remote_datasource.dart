import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:donaty_movil/core/constants/donation_endpoints.dart';
import 'package:donaty_movil/core/constants/campaign_endpoints.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/data/models/donation_model.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_image_analysis.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';

class DonationRemoteDataSource {
  final Dio dio;

  DonationRemoteDataSource(this.dio);

  Future<T> _guard<T>(
    Future<T> Function() action, {
    required String notFoundMessage,
    bool includeServerErrorDetails = false,
    bool includeUnexpectedErrorDetails = false,
  }) async {
    try {
      return await action();
    } on DioException catch (e) {
      debugPrint('Dio error statusCode=${e.response?.statusCode}');
      debugPrint('Dio error response.data=${e.response?.data}');
      throw mapDioError(
        e,
        notFoundMessage: notFoundMessage,
        includeServerErrorDetails: includeServerErrorDetails,
      );
    } on Failure {
      rethrow;
    } on FormatException catch (e) {
      debugPrint('Respuesta de donaciones no válida: ${e.message}');
      throw Failure('El servidor devolvió datos no válidos: ${e.message}');
    } catch (e) {
      debugPrint('Error en donaciones: $e');
      throw Failure(
        includeUnexpectedErrorDetails
            ? 'No se pudo procesar la respuesta del servidor: $e'
            : 'Respuesta inesperada del servidor',
      );
    }
  }

  // ---------- Lectura de respuestas ----------

  List<DonationModel> _parseList(dynamic data) {
    final dynamic list;

    if (data is List) {
      list = data;
    } else if (data is Map) {
      list = data['items'] ?? data['donaciones'];
    } else {
      list = null;
    }

    if (list is! List) {
      throw const Failure('Respuesta inesperada del servidor');
    }

    final donations = <DonationModel>[];
    for (final item in list) {
      if (item is! Map) {
        throw const Failure(
          'El servidor devolvió un registro de donación no válido',
        );
      }
      donations.add(DonationModel.fromJson(Map<String, dynamic>.from(item)));
    }
    return donations;
  }

  // ---------- Datos enviados al servidor ----------

  Future<Map<String, dynamic>> _payload(DonationInput input) async {
    final fields = donationFormFields(input);
    final imagePath = input.imagePath;
    if (imagePath != null && imagePath.isNotEmpty) {
      final file = File(imagePath);
      try {
        if (!await file.exists()) {
          throw const Failure(
            'La foto seleccionada ya no está disponible. Vuelve a elegirla.',
          );
        }
        if ((await file.readAsBytes()).isEmpty) {
          throw const Failure(
            'La foto seleccionada ya no está disponible. Vuelve a elegirla.',
          );
        }
        fields['imagen'] = await MultipartFile.fromFile(imagePath);
      } on Failure {
        rethrow;
      } on FileSystemException catch (error, stackTrace) {
        debugPrint('No se pudo leer la foto de la donación: $error');
        debugPrintStack(stackTrace: stackTrace);
        throw const Failure(
          'No se pudo leer la foto seleccionada. Vuelve a elegirla antes de registrar la donación.',
        );
      }
    }
    return fields;
  }

  Map<String, dynamic> donationFormFields(DonationInput input) {
    return <String, dynamic>{
      'tipo': 'fisica',
      if (input.campanaId.trim().isNotEmpty) 'campana': input.campanaId.trim(),
      'categoria': input.categoriaId.trim(),
      'nombreBien': input.nombreBien.trim(),
      if (input.subcategoriaId.trim().isNotEmpty)
        'subcategoria': input.subcategoriaId.trim(),
      'descripcion': input.descripcion.trim(),
      'cantidad': input.cantidad,
      'metadata': jsonEncode({
        'cantidad': input.cantidad,
        if (input.customFields.isNotEmpty) 'campos': input.customFields,
      }),

      if (!input.telefonoDesdePerfil && !input.omitirDireccionEntrega)
        'direccionEntrega': input.direccionEntrega.trim(),
      if (!input.telefonoDesdePerfil)
        'telefonoContacto': input.telefonoContacto.trim(),
      if (input.telefonoDesdePerfil)
        'metodoEntrega': 'punto_recoleccion'
      else if (input.metodoEntrega != null)
        'metodoEntrega': input.metodoEntrega,
      if (!input.telefonoDesdePerfil && input.puntoRecoleccionId != null)
        'puntoRecoleccionId': input.puntoRecoleccionId,
      if (!input.telefonoDesdePerfil &&
          input.referenciasEntrega?.trim().isNotEmpty == true)
        'referenciasEntrega': input.referenciasEntrega!.trim(),
      if (!input.telefonoDesdePerfil &&
          input.direccionAlternativa?.trim().isNotEmpty == true)
        'direccionAlternativa': input.direccionAlternativa!.trim(),
      if (!input.telefonoDesdePerfil &&
          input.locationLatitude != null &&
          input.locationLongitude != null)
        'ubicacionRecoleccion': jsonEncode({
          'latitude': input.locationLatitude,
          'longitude': input.locationLongitude,
          'source': input.locationSource ?? 'map',
          'isSimulated': input.locationSource == 'simulated',
          if (input.collectionBuildingId != null)
            'buildingId': input.collectionBuildingId,
          if (input.collectionBuildingName != null)
            'buildingName': input.collectionBuildingName,
        }),
    };
  }

  Future<DonationImageAnalysis> analyzeDonationImage({
    required String imagePath,
    required String campaignId,
    required String categoryId,
  }) {
    return _guard(() async {
      final response = await dio.post(
        DonationEndpoints.analyzeImage,
        data: FormData.fromMap({
          'imagen': await MultipartFile.fromFile(imagePath),
          'campanaId': campaignId.trim(),
          if (categoryId.trim().isNotEmpty) 'categoriaId': categoryId.trim(),
        }),
      );

      final responseBody = response.data;
      final body = responseBody is Map && responseBody['data'] is Map
          ? responseBody['data'] as Map
          : responseBody;
      if (body is! Map || body['sugerencias'] is! Map) {
        throw const Failure(
          'La respuesta del análisis no tiene sugerencias válidas',
        );
      }
      return DonationImageAnalysis.fromJson(Map<String, dynamic>.from(body));
    }, notFoundMessage: 'No se encontró la ruta para analizar la imagen');
  }

  DonationActionResult _result(dynamic data, String fallback) {
    if (data is Map) {
      final message = data['msg'] ?? data['message'];

      if (message != null && message.toString().trim().isNotEmpty) {
        return DonationActionResult(
          message.toString(),
          donation: _returnedDonation(data),
        );
      }
    }

    return DonationActionResult(fallback, donation: _returnedDonation(data));
  }

  DonationModel? _returnedDonation(dynamic response) {
    if (response is! Map) return null;
    final envelope = Map<String, dynamic>.from(response);
    final donationJson = _findDonation(envelope);
    if (donationJson == null) return null;

    final assignmentFields = [
      'puntoRecoleccion',
      'puntoRecoleccionRef',
      'punto',
      'collectionPoint',
      'recolectorResponsable',
      'responsableVigente',
      'responsable',
      'assignedCollector',
      'recolectorAsignado',
      'recolector',
      'recolectoresAsignados',
      'historialEstados',
      'historialRecolectores',
      'evidencias',
      'evidences',
      'evidenciasRecoleccion',
      'entregas',
      'entrega',
      'ubicacionRecolector',
      'ubicacionResponsable',
      'gpsActivo',
      'gpsActualizadoEn',
    ];
    final donationWithAssignment = Map<String, dynamic>.from(donationJson);
    for (final field in assignmentFields) {
      if (!donationWithAssignment.containsKey(field) &&
          envelope.containsKey(field)) {
        donationWithAssignment[field] = envelope[field];
      }
    }
    final assignment =
        donationWithAssignment['asignacion'] ?? envelope['asignacion'];
    if (assignment is Map) {
      final point = assignment['puntoRecoleccion'];
      final collector = assignment['recolector'];
      if (point is Map && donationWithAssignment['puntoRecoleccion'] is! Map) {
        donationWithAssignment['puntoRecoleccion'] = point;
      }
      if (collector is Map &&
          donationWithAssignment['recolectorResponsable'] is! Map) {
        donationWithAssignment['recolectorResponsable'] = collector;
      }
    }
    return DonationModel.fromJson(donationWithAssignment);
  }

  Map<String, dynamic>? _findDonation(Map<String, dynamic> response) {
    final hasId = response['_id'] != null || response['id'] != null;
    final looksLikeDonation = [
      'tipo',
      'nombreBien',
      'categoria',
      'estado',
      'puntoRecoleccion',
      'puntoRecoleccionRef',
    ].any(response.containsKey);
    if (hasId && looksLikeDonation) return response;

    for (final key in const ['donacion', 'donation', 'data', 'result']) {
      final nested = response[key];
      if (nested is! Map) continue;
      final nestedMap = Map<String, dynamic>.from(nested);
      final donation = _findDonation(nestedMap);
      if (donation == null) continue;
      final result = Map<String, dynamic>.from(donation);
      for (final field in const [
        'puntoRecoleccion',
        'puntoRecoleccionRef',
        'punto',
        'collectionPoint',
        'recolectorResponsable',
        'responsableVigente',
        'responsable',
        'assignedCollector',
        'recolectorAsignado',
        'recolector',
        'recolectoresAsignados',
        'historialEstados',
        'historialRecolectores',
        'evidencias',
        'evidences',
        'evidenciasRecoleccion',
        'entregas',
        'entrega',
        'ubicacionRecolector',
        'ubicacionResponsable',
        'gpsActivo',
        'gpsActualizadoEn',
        'asignacion',
      ]) {
        if (!result.containsKey(field) && response.containsKey(field)) {
          result[field] = response[field];
        }
      }
      return result;
    }
    return null;
  }

  // ---------- Donante con cuenta ----------

  Future<List<DonationModel>> getMyDonations() {
    return _guard(
      () async {
        final response = await dio.get(DonationEndpoints.mine);
        return _parseList(response.data);
      },
      notFoundMessage:
          'No se encontró la ruta de donaciones. Revisa donation_endpoints.dart',
    );
  }

  Future<DonationActionResult> createDonation(DonationInput input) {
    return _guard(() async {
      final payload = await _payload(input);
      final response = await dio.post(
        DonationEndpoints.create,
        data: FormData.fromMap(payload),
        options: Options(
          extra: {
            'offlinePayload': {
              'body': donationFormFields(input),
              'files': [
                if (input.imagePath?.isNotEmpty == true)
                  {'field': 'imagen', 'path': input.imagePath!},
              ],
            },
          },
        ),
      );

      return _result(
        response.data,
        'Donación registrada correctamente. '
        'Quedó pendiente de recolección.',
      );
    }, notFoundMessage: 'No se encontró la ruta para registrar donaciones');
  }

  Future<DonationActionResult> updateDonation(String id, DonationInput input) {
    return _guard(() async {
      final response = await dio.patch(
        DonationEndpoints.update(id),
        data: FormData.fromMap(await _payload(input)),
      );

      return _result(response.data, 'Donación actualizada correctamente');
    }, notFoundMessage: 'No se encontró la donación o la ruta para editarla');
  }

  Future<DonationActionResult> deleteDonation(String id) {
    return _guard(() async {
      final response = await dio.delete(DonationEndpoints.delete(id));

      return _result(response.data, 'Donación eliminada correctamente');
    }, notFoundMessage: 'No se encontró la donación o la ruta para eliminarla');
  }

  // ---------- Recolector: persona sin cuenta ----------

  Future<DonationActionResult> registerExternalDonation({
    required ExternalDonorInput donor,
    required DonationInput donation,
  }) {
    return _guard(
      () async {
        final donationFields = await _payload(donation);
        final payload = <String, dynamic>{
          'donanteExterno': jsonEncode(donor.toJson()),
          ...donationFields,
        };

        final response = await dio.post(
          DonationEndpoints.registerForExternalDonor,
          data: FormData.fromMap(payload),
          options: Options(
            extra: {
              'offlinePayload': {
                'body': {
                  'donanteExterno': jsonEncode(donor.toJson()),
                  ...donationFormFields(donation),
                },
                'files': [
                  if (donation.imagePath?.isNotEmpty == true)
                    {'field': 'imagen', 'path': donation.imagePath!},
                ],
              },
            },
          ),
        );

        return _result(
          response.data,
          'Donación de la persona registrada correctamente',
        );
      },
      notFoundMessage:
          'No se encontró la ruta para registrar donaciones de personas sin cuenta',
      includeServerErrorDetails: true,
      includeUnexpectedErrorDetails: true,
    );
  }

  // ---------- Recolector: consultar donaciones asignadas ----------
  Future<List<DonationModel>> getAssignedDonations() {
    return _guard(() async {
      final response = await dio.get(DonationEndpoints.assigned);

      return _parseList(response.data);
    }, notFoundMessage: 'No se encontró la ruta de tus donaciones');
  }

  Future<List<DonationModel>> getCampaignCollectorHistory({
    required String campaignId,
    String query = '',
    String periodoAcademico = '',
    String estado = '',
    String collectorId = '',
  }) {
    return _guard(() async {
      final response = await dio.get(
        CampaignEndpoints.collectorDonationHistory(campaignId),
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (periodoAcademico.trim().isNotEmpty)
            'periodoAcademico': periodoAcademico.trim(),
          if (estado.trim().isNotEmpty) 'estado': estado.trim(),
          if (collectorId.trim().isNotEmpty) 'recolectorId': collectorId.trim(),
        },
      );
      return _parseList(response.data);
    }, notFoundMessage: 'No se encontró el historial de donaciones de campaña');
  }

  Future<DonationModel> getDonationById(String id) {
    return _guard(() async {
      final response = await dio.get(DonationEndpoints.detail(id));
      final body = response.data;
      final donationJson = body is Map
          ? _findDonation(Map<String, dynamic>.from(body))
          : null;
      if (donationJson == null) {
        throw const Failure(
          'El servidor no devolvió el detalle de la donación.',
        );
      }
      final donation = DonationModel.fromJson(donationJson);
      if (donation.id != id) {
        throw const Failure('El servidor devolvió otra donación.');
      }
      return donation;
    }, notFoundMessage: 'No se encontró la donación o su ruta de detalle.');
  }

  Future<DonationActionResult> markPendingPickup(String id) {
    return _runCollectorTransition(
      DonationEndpoints.markPendingPickup(id),
      'Donación pendiente de recolección',
      'No se encontró la donación o la ruta para iniciar la recolección',
    );
  }

  Future<DonationActionResult> collectDonation(
    String id, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  }) {
    return _runCollectorTransition(
      DonationEndpoints.collect(id),
      'Donación marcada como recolectada',
      'No se encontró la donación o la ruta para recolectarla',
      evidencePaths: evidencePaths,
      evidenceStage: 'recepcion',
      idempotencyKey: idempotencyKey,
    );
  }

  Future<DonationActionResult> classifyDonation(
    String id, {
    required List<ClassifiedProduct> products,
  }) {
    return _guard(
      () async {
        if (products.isEmpty) {
          throw const Failure('Registra al menos un producto para clasificar.');
        }
        final classification = products.first;
        final classificationId = classification.classificationId.trim();
        final classificationName = classification.category.trim();
        if (classificationId.isEmpty && classificationName.isEmpty) {
          throw const Failure('Selecciona o escribe una clasificación.');
        }
        final response = await dio.patch(
          DonationEndpoints.classify(id),
          data: classificationId.isNotEmpty
              ? {'clasificacionId': classificationId}
              : {'nombre': classificationName},
        );
        return _result(response.data, 'Donación clasificada correctamente');
      },
      notFoundMessage: 'No se encontró la donación o la ruta para clasificarla',
    );
  }

  Future<DonationActionResult> startDelivery(String id) {
    return _runCollectorTransition(
      DonationEndpoints.startDelivery(id),
      'Donación puesta en entrega',
      'No se encontró la donación o la ruta para iniciar la entrega',
    );
  }

  Future<DonationActionResult> _runCollectorTransition(
    String path,
    String fallback,
    String notFoundMessage, {
    List<String> evidencePaths = const [],
    String evidenceStage = '',
    String idempotencyKey = '',
  }) {
    return _guard(() async {
      if (evidenceStage == 'recepcion' &&
          (evidencePaths.isEmpty ||
              evidencePaths.length > 2 ||
              idempotencyKey.trim().isEmpty)) {
        throw const Failure(
          'Adjunta una o dos fotografías de recepción antes de recolectar.',
        );
      }
      final response = await dio.patch(
        path,
        data: evidencePaths.isEmpty
            ? <String, dynamic>{}
            : await _evidencePayload(
                evidencePaths,
                evidenceStage,
                idempotencyKey,
              ),
        options: _evidenceOptions(
          evidencePaths,
          idempotencyKey,
          stage: evidenceStage,
        ),
      );
      return _result(response.data, fallback);
    }, notFoundMessage: notFoundMessage);
  }

  Future<FormData> _evidencePayload(
    List<String> evidencePaths,
    String stage,
    String idempotencyKey, {
    Map<String, String> additionalFields = const {},
  }) async {
    final form = FormData();
    form.fields
      ..add(MapEntry('etapa', stage))
      ..add(MapEntry('idempotencyKey', idempotencyKey));
    form.fields.addAll(additionalFields.entries);
    for (final path in evidencePaths) {
      final file = File(path);
      if (!await file.exists()) {
        throw const Failure(
          'Una fotografía seleccionada ya no está disponible.',
        );
      }
      if (await file.length() == 0) {
        throw const Failure('Una fotografía seleccionada está vacía.');
      }
      final handle = await file.open();
      try {
        await handle.read(1);
      } finally {
        await handle.close();
      }
      form.files.add(
        MapEntry('evidencias', await MultipartFile.fromFile(path)),
      );
    }
    return form;
  }

  Options? _evidenceOptions(
    List<String> paths,
    String idempotencyKey, {
    String stage = 'devolucion',
    Map<String, String> additionalFields = const {},
    String fileField = 'evidencias',
  }) {
    if (paths.isEmpty && idempotencyKey.isEmpty) return null;
    return Options(
      headers: {
        if (idempotencyKey.isNotEmpty) 'Idempotency-Key': idempotencyKey,
      },
      extra: {
        'offlinePayload': {
          'body': {
            if (stage.isNotEmpty) 'etapa': stage,
            if (idempotencyKey.isNotEmpty) 'idempotencyKey': idempotencyKey,
            ...additionalFields,
          },
          'files': [
            for (final path in paths) {'field': fileField, 'path': path},
          ],
        },
      },
    );
  }

  // ---------- Recolector: entregar ----------

  Future<DonationActionResult> deliverDonation(
    String id, {
    required List<String> evidencePaths,
    required String idempotencyKey,
    required Map<String, String> deliveryDetails,
  }) {
    return _guard(() async {
      if (evidencePaths.length != 1 || idempotencyKey.trim().isEmpty) {
        throw const Failure(
          'Selecciona una fotografía de entrega antes de confirmar.',
        );
      }
      final fields = <String, dynamic>{
        ...deliveryDetails,
        'idempotencyKey': idempotencyKey,
        'imagen': await MultipartFile.fromFile(evidencePaths.single),
      };
      final response = await dio.patch(
        DonationEndpoints.deliver(id),
        data: FormData.fromMap(fields),
        options: Options(
          headers: {'Idempotency-Key': idempotencyKey},
          extra: {
            'offlinePayload': {
              'body': {...deliveryDetails, 'idempotencyKey': idempotencyKey},
              'files': [
                {'field': 'imagen', 'path': evidencePaths.single},
              ],
            },
          },
        ),
      );

      return _result(response.data, 'Donación marcada como entregada');
    }, notFoundMessage: 'No se encontró la donación o la ruta para entregarla');
  }

  // ---------- Recolector: devoluciones ----------
  // Estos métodos requieren que las rutas estén disponibles en el servidor.

  Future<DonationActionResult> returnDonation(
    String id,
    String reason, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  }) {
    return _guard(() async {
      if (evidencePaths.isEmpty ||
          evidencePaths.length > 2 ||
          idempotencyKey.trim().isEmpty) {
        throw const Failure(
          'Adjunta una o dos fotografías antes de devolver la donación.',
        );
      }
      final response = await dio.patch(
        DonationEndpoints.returnDonation(id),
        data: await _evidencePayload(
          evidencePaths,
          'devolucion',
          idempotencyKey,
          additionalFields: {
            if (reason.trim().isNotEmpty) 'motivoDevolucion': reason.trim(),
          },
        ),
        options: _evidenceOptions(
          evidencePaths,
          idempotencyKey,
          stage: 'devolucion',
          additionalFields: {
            if (reason.trim().isNotEmpty) 'motivoDevolucion': reason.trim(),
          },
        ),
      );

      return _result(
        response.data,
        'La donación quedó en estado de devolución',
      );
    }, notFoundMessage: 'No se encontró la donación o la ruta de devolución');
  }

  Future<DonationActionResult> confirmReturn(
    String id, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  }) {
    return _guard(
      () async {
        if (evidencePaths.isEmpty ||
            evidencePaths.length > 2 ||
            idempotencyKey.trim().isEmpty) {
          throw const Failure(
            'Adjunta una o dos fotografías antes de confirmar la devolución.',
          );
        }
        final response = await dio.patch(
          DonationEndpoints.confirmReturn(id),
          data: await _evidencePayload(
            evidencePaths,
            'devolucion',
            idempotencyKey,
          ),
          options: _evidenceOptions(
            evidencePaths,
            idempotencyKey,
            stage: 'devolucion',
          ),
        );

        return _result(
          response.data,
          'La devolución fue confirmada correctamente',
        );
      },
      notFoundMessage:
          'No se encontró la donación o la ruta para confirmar la devolución',
    );
  }
}
