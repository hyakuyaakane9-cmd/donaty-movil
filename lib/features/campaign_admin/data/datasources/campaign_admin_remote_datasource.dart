import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_admin_models.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';

class CampaignAdminRemoteDataSource {
  final Dio dio;

  CampaignAdminRemoteDataSource(this.dio);

  Future<T> _guard<T>(
    Future<T> Function() action, {
    required String notFoundMessage,
  }) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw mapDioError(
        e,
        notFoundMessage: notFoundMessage,
        includeServerErrorDetails: true,
      );
    } on Failure {
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('Error en gestión de campañas (${e.runtimeType}): $e');
      debugPrintStack(stackTrace: stackTrace);
      throw Failure('No se pudo procesar la solicitud de campaña: $e');
    }
  }

  /// "YYYY-MM-DD" para conservar el mismo día elegido al guardar.
  String? _dateOnly(DateTime? d) {
    if (d == null) return null;
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year.toString().padLeft(4, '0')}-$month-$day';
  }

  Future<FormData> _payload(
    CampaignInput input, {
    bool includeActive = false,
  }) async {
    final fields = <String, dynamic>{
      'nombre': input.nombre,
      'descripcion': input.descripcion,
      'numeroRecolectores': input.numeroRecolectores,
      'metaDonaciones': input.metaDonaciones?.toString() ?? '',
      'fechaInicio': _dateOnly(input.fechaInicio) ?? '',
      'fechaFin': _dateOnly(input.fechaFin) ?? '',
      'periodoAcademico': input.periodoAcademico,
      'diasAtencion': jsonEncode(input.diasAtencion),
      'horaInicio': input.horaInicio,
      'horaFin': input.horaFin,
      'ubicacion': input.ubicacion.trim(),
      if (includeActive) 'activa': input.activa,
    };
    final imagePath = input.imagePath;
    if (imagePath != null && imagePath.isNotEmpty) {
      try {
        fields['imagen'] = await MultipartFile.fromFile(imagePath);
      } on FileSystemException catch (error, stackTrace) {
        debugPrint('No se pudo leer la imagen de campaña: $error');
        debugPrintStack(stackTrace: stackTrace);
        throw const Failure(
          'No se pudo leer la imagen seleccionada. Vuelve a elegirla e inténtalo otra vez.',
        );
      }
    }
    return FormData.fromMap(fields);
  }

  Future<List<AdminCampaign>> getCampaigns() {
    return _guard(
      () async {
        final response = await dio.get(CampaignAdminEndpoints.list);
        final data = response.data;
        final list = data is List
            ? data
            : (data is Map<String, dynamic> ? data['campanas'] : null);
        if (list is! List) {
          throw const Failure('Respuesta inesperada del servidor');
        }
        return list
            .whereType<Map<String, dynamic>>()
            .map(AdminCampaignModel.fromJson)
            .toList();
      },
      notFoundMessage:
          'No se encontró la ruta de campañas. Revisa campaign_admin_endpoints.dart',
    );
  }

  Future<CampaignSaveResult> createCampaign(CampaignInput input) {
    return _guard(() async {
      final response = await dio.post(
        CampaignAdminEndpoints.create,
        data: await _payload(input, includeActive: true),
      );
      return _parseSave(
        response.data,
        'Campaña creada correctamente',
        statusCode: response.statusCode,
      );
    }, notFoundMessage: 'No se encontró la ruta para crear campañas');
  }

  Future<CampaignSaveResult> updateCampaign(String id, CampaignInput input) {
    return _guard(() async {
      final response = await dio.patch(
        CampaignAdminEndpoints.update(id),
        data: await _payload(input),
      );
      return _parseSave(
        response.data,
        'Campaña actualizada correctamente',
        statusCode: response.statusCode,
      );
    }, notFoundMessage: 'No se encontró la campaña o la ruta para editarla');
  }

  Future<CampaignSaveResult> setActive(String id, bool active) {
    return _guard(
      () async {
        final response = await dio.patch(
          CampaignAdminEndpoints.update(id),
          data: {'activa': active},
        );
        return _parseSave(
          response.data,
          active
              ? 'Campaña activada correctamente'
              : 'Campaña desactivada correctamente',
          statusCode: response.statusCode,
        );
      },
      notFoundMessage:
          'No se encontró la campaña o la ruta para cambiar su estado',
    );
  }

  Future<CampaignSaveResult> setStatus(String id, String status) {
    final message = switch (status) {
      'finalizada' => 'Campaña finalizada correctamente',
      _ => 'Estado de campaña actualizado correctamente',
    };
    return _guard(
      () async {
        final response = await dio.patch(
          CampaignAdminEndpoints.update(id),
          data: {'estado': status},
        );
        return _parseSave(
          response.data,
          message,
          statusCode: response.statusCode,
        );
      },
      notFoundMessage:
          'No se encontró la campaña o la ruta para cambiar su estado',
    );
  }

  Future<CampaignDeleteResult> deleteCampaign(String id) {
    return _guard(() async {
      final response = await dio.delete(CampaignAdminEndpoints.delete(id));
      final data = response.data;
      final message = data is Map<String, dynamic>
          ? (data['msg'] ?? 'Campaña eliminada correctamente').toString()
          : 'Campaña eliminada correctamente';
      return CampaignDeleteResult(id: id, message: message);
    }, notFoundMessage: 'No se encontró la campaña o la ruta para eliminarla');
  }

  Future<CampaignDonationsResult> getDonations(String id) {
    return _guard(() async {
      final response = await dio.get(CampaignAdminEndpoints.donations(id));
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const Failure('Respuesta inesperada del servidor');
      }
      final campaignJson = data['campana'];
      final list = data['donaciones'];
      if (campaignJson is! Map<String, dynamic> || list is! List) {
        throw const Failure('Respuesta inesperada del servidor');
      }
      final donations = list
          .whereType<Map<String, dynamic>>()
          .map(CampaignDonationModel.fromJson)
          .toList();
      final campaign = AdminCampaignModel.fromJson(
        campaignJson,
      ).copyWith(totalDonaciones: donations.length);
      final deliveryJson = data['entregaGeneral'];
      final rawClassifications = data['clasificacionPorPunto'];
      return CampaignDonationsResult(
        campaign: campaign,
        donations: donations,
        delivery: deliveryJson is Map
            ? CampaignDelivery.fromJson(deliveryJson)
            : null,
        classificationsByPoint: rawClassifications is List
            ? rawClassifications
                  .whereType<Map>()
                  .map(CampaignPointClassificationSummary.fromJson)
                  .toList()
            : const [],
      );
    }, notFoundMessage: 'No se encontró la campaña o la ruta de donaciones');
  }

  Future<List<CampaignCollectionPoint>> getCollectionPoints(String campaignId) {
    return _guard(() async {
      final response = await dio.get(
        CampaignAdminEndpoints.collectionPoints(campaignId),
      );
      final data = response.data;
      List<dynamic> list = const <dynamic>[];
      if (data is List) {
        list = data;
      } else if (data is Map) {
        final payload = data['puntos'] ?? data['points'] ?? data['data'];
        if (payload is List) list = payload;
      }
      return list
          .whereType<Map<String, dynamic>>()
          .map(CampaignCollectionPointModel.fromJson)
          .toList();
    }, notFoundMessage: 'No se encontró la ruta para consultar puntos');
  }

  Future<List<CampaignCollectorPointRole>> getCollectorPointRoles(
    String campaignId,
  ) {
    return _guard(() async {
      final response = await dio.get(
        CampaignAdminEndpoints.collectorDistribution(campaignId),
      );
      final snapshot = CampaignAssignmentSnapshot.fromJson(response.data);
      final roles = <CampaignCollectorPointRole>[];
      final seen = <String>{};

      for (final point in snapshot.points) {
        for (final collector in point.collectors) {
          if (collector.id.isEmpty) continue;
          final key = '${point.pointId}:${collector.id}';
          if (!seen.add(key)) continue;
          roles.add(
            CampaignCollectorPointRole(
              pointId: point.pointId,
              collectorId: collector.id,
              role:
                  collector.pointRole == 'principal' ||
                      collector.id == point.principalCollectorId
                  ? 'principal'
                  : 'secundario',
            ),
          );
        }

        final principalId = point.principalCollectorId;
        if (principalId.isNotEmpty &&
            seen.add('${point.pointId}:$principalId')) {
          roles.add(
            CampaignCollectorPointRole(
              pointId: point.pointId,
              collectorId: principalId,
              role: 'principal',
            ),
          );
        }
      }

      return roles;
    }, notFoundMessage: 'No se encontró la distribución de recolectores.');
  }

  Future<CampaignCollectionPoint> createCollectionPoint(
    String campaignId, {
    required String edificio,
    required String piso,
    required String aula,
  }) {
    return _guard(() async {
      final response = await dio.post(
        CampaignAdminEndpoints.collectionPoints(campaignId),
        data: {
          'edificio': edificio.trim(),
          'piso': piso.trim(),
          'aula': aula.trim(),
        },
      );
      final body = response.data;
      final pointJson = body is Map<String, dynamic>
          ? (body['punto'] ?? body['point'] ?? body['data'] ?? body)
          : null;
      if (pointJson is! Map<String, dynamic>) {
        throw const Failure('Respuesta inesperada del servidor');
      }
      return CampaignCollectionPointModel.fromJson(pointJson);
    }, notFoundMessage: 'No se encontró la ruta para crear puntos');
  }

  Future<CampaignCollectionPoint> updateCollectionPoint(
    String campaignId,
    String pointId, {
    required String edificio,
    required String piso,
    required String aula,
  }) {
    return _guard(() async {
      final response = await dio.patch(
        CampaignAdminEndpoints.collectionPoint(campaignId, pointId),
        data: {
          'edificio': edificio.trim(),
          'piso': piso.trim(),
          'aula': aula.trim(),
        },
      );
      final body = response.data;
      final pointJson = body is Map<String, dynamic>
          ? (body['punto'] ?? body['point'] ?? body['data'] ?? body)
          : null;
      if (pointJson is! Map<String, dynamic>) {
        throw const Failure('Respuesta inesperada del servidor');
      }
      return CampaignCollectionPointModel.fromJson(pointJson);
    }, notFoundMessage: 'No se encontró la ruta para editar puntos');
  }

  Future<void> deleteCollectionPoint(String campaignId, String pointId) {
    return _guard(() async {
      await dio.delete(
        CampaignAdminEndpoints.collectionPoint(campaignId, pointId),
      );
    }, notFoundMessage: 'No se encontró la ruta para eliminar puntos');
  }

  Future<CampaignDistributionSummary> distributeCollectors(
    String campaignId,
    List<String> collectorIds,
  ) {
    return _guard(() async {
      final response = await dio.post(
        CampaignAdminEndpoints.distributeCollectors(campaignId),
        data: {'recolectores': collectorIds},
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const Failure('Respuesta inesperada del servidor');
      }
      final capacity = body['capacidadTotal'] is num
          ? (body['capacidadTotal'] as num).toInt()
          : 0;
      final points = body['puntosDisponibles'] is num
          ? (body['puntosDisponibles'] as num).toInt()
          : 0;
      final recolectores = body['recolectoresAsignados'] is num
          ? (body['recolectoresAsignados'] as num).toInt()
          : collectorIds.length;
      final assignedPoints = body['puntosConRecoletores'] is num
          ? (body['puntosConRecoletores'] as num).toInt()
          : 0;
      final skipped = body['recolectoresSinAsignar'] is List
          ? body['recolectoresSinAsignar'].whereType<String>().toList()
          : <String>[];
      final message = (body['msg'] ?? body['message'] ?? '').toString();
      return CampaignDistributionSummary(
        capacidadTotal: capacity,
        puntosDisponibles: points,
        recolectoresAsignados: recolectores,
        puntosConRecoletores: assignedPoints,
        recolectoresSinAsignar: skipped,
        mensaje: message,
      );
    }, notFoundMessage: 'No se encontró la ruta de distribución automática');
  }

  CampaignSaveResult _parseSave(
    dynamic data,
    String fallbackMessage, {
    int? statusCode,
  }) {
    final responseJson = _stringKeyedMap(data);
    if (responseJson == null) {
      final status = statusCode == null ? '' : ' HTTP $statusCode';
      throw Failure(
        'El servidor respondió$status, pero el cuerpo no es un objeto JSON '
        '(tipo recibido: ${data.runtimeType}).',
      );
    }
    final campaignJson = _stringKeyedMap(responseJson['campana']);
    if (campaignJson == null) {
      final receivedKeys = responseJson.keys.join(', ');
      final status = statusCode == null ? '' : ' (HTTP $statusCode)';
      throw Failure(
        'El servidor respondió$status, pero no incluyó una campaña en el campo '
        '"campana". Campos recibidos: ${receivedKeys.isEmpty ? '(ninguno)' : receivedKeys}.',
      );
    }
    return CampaignSaveResult(
      campaign: AdminCampaignModel.fromJson(campaignJson),
      message: (responseJson['msg'] ?? fallbackMessage).toString(),
    );
  }
}

Map<String, dynamic>? _stringKeyedMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is! Map) return null;

  final result = <String, dynamic>{};
  for (final entry in value.entries) {
    if (entry.key is String) result[entry.key as String] = entry.value;
  }
  return result;
}
