import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/constants/campaign_endpoints.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/campaigns/data/models/campaign_history_entry_model.dart';
import 'package:donaty_movil/features/campaigns/data/models/campaign_model.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_input.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_readiness.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_classification.dart';

class CampaignRemoteDataSource {
  final Dio dio;

  CampaignRemoteDataSource(this.dio);

  Future<List<CampaignModel>> getCampaigns({
    String query = '',
    String periodoAcademico = '',
  }) async {
    try {
      final response = await dio.get(
        CampaignEndpoints.list,
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (periodoAcademico.trim().isNotEmpty)
            'periodoAcademico': periodoAcademico.trim(),
        },
      );
      return _extractList(
        response.data,
      ).whereType<Map<String, dynamic>>().map(CampaignModel.fromJson).toList();
    } on DioException catch (e) {
      throw mapDioError(
        e,
        notFoundMessage:
            'No se encontró la ruta de campañas. Revisa campaign_endpoints.dart',
      );
    } catch (e) {
      debugPrint('Error parseando campañas: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  Future<List<CampaignModel>> getCollectorCampaignHistory({
    required String collectorId,
    String query = '',
    String periodoAcademico = '',
  }) async {
    try {
      final response = await dio.get(
        CampaignEndpoints.history,
        queryParameters: {
          'recolectorId': collectorId,
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (periodoAcademico.trim().isNotEmpty)
            'periodoAcademico': periodoAcademico.trim(),
        },
      );
      return _extractList(
        response.data,
      ).whereType<Map<String, dynamic>>().map(CampaignModel.fromJson).toList();
    } on DioException catch (e) {
      throw mapDioError(
        e,
        notFoundMessage:
            'No se encontró la ruta del historial de campañas del recolector.',
      );
    } catch (e) {
      debugPrint('Error parseando campañas del recolector: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  Future<CampaignDeliveryReadiness> getCampaignDeliveryReadiness(
    String campaignId,
  ) async {
    try {
      final response = await dio.get(
        CampaignEndpoints.campaignDeliveryReadiness(campaignId),
      );
      if (response.data is! Map) {
        throw const Failure(
          'El servidor no devolvió el estado de la entrega general.',
        );
      }
      final readiness = CampaignDeliveryReadiness.fromJson(
        Map<dynamic, dynamic>.from(response.data as Map),
      );
      if (readiness.campaignId != campaignId) {
        throw const Failure(
          'El estado de entrega recibido corresponde a otra campaña.',
        );
      }
      return readiness;
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage:
            'No se encontró la consulta del estado de entrega de campaña.',
      );
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error leyendo disponibilidad de entrega general: $error');
      throw const Failure(
        'No se pudo verificar si la campaña está lista para la entrega.',
      );
    }
  }

  Future<CampaignDelivery> registerCampaignDelivery(
    String campaignId,
    CampaignDeliveryInput input,
  ) async {
    try {
      if (input.receiverName.trim().isEmpty ||
          input.receiverIdentification.trim().isEmpty ||
          input.institution.trim().isEmpty) {
        throw const Failure(
          'Completa el nombre, la identificación y la institución receptora.',
        );
      }
      final payload = {
        'recibeNombre': input.receiverName.trim(),
        'recibeIdentificacion': input.receiverIdentification.trim(),
        'recibeInstitucion': input.institution.trim(),
        'fecha': input.date.toUtc().toIso8601String(),
        'observacion': input.observation.trim(),
      };
      final response = await dio.post(
        CampaignEndpoints.registerCampaignDelivery(campaignId),
        data: payload,
        options: Options(
          extra: {
            'offlinePayload': {
              'body': payload,
              'files': <Map<String, String>>[],
            },
          },
        ),
      );
      final body = response.data;
      final delivery = body is Map ? body['entregaGeneral'] : null;
      final result = CampaignDelivery.fromJson(delivery ?? body);
      if (!result.registered) {
        throw const Failure(
          'El servidor no devolvió el registro de entrega general.',
        );
      }
      return result;
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage:
            'No se encontró el registro de entrega general de campaña.',
        includeServerErrorDetails: true,
      );
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error registrando entrega general de campaña: $error');
      throw const Failure('No se pudo registrar la entrega general.');
    }
  }

  Future<CampaignDelivery?> getCampaignDelivery(String campaignId) async {
    try {
      final response = await dio.get(
        CampaignEndpoints.campaignDelivery(campaignId),
      );
      final delivery = CampaignDelivery.fromJson(response.data);
      return delivery.registered ? delivery : null;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontró el registro de entrega de campaña.',
        includeServerErrorDetails: true,
      );
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error consultando la entrega de campaña: $error');
      throw const Failure('No se pudo consultar la entrega de campaña.');
    }
  }

  Future<List<CampaignClassification>> getCampaignClassifications({
    required String campaignId,
    String? pointId,
  }) async {
    try {
      final response = await dio.get(
        CampaignEndpoints.campaignClassifications(campaignId),
        queryParameters: {
          if (pointId != null && pointId.trim().isNotEmpty)
            'puntoId': pointId.trim(),
        },
      );
      final payload = response.data is Map
          ? (response.data['clasificaciones'] ?? response.data['data'])
          : response.data;
      if (payload is! List) {
        throw const Failure(
          'El servidor no devolvió una lista de clasificaciones.',
        );
      }
      final classifications = <CampaignClassification>[];
      for (final item in payload) {
        if (item is! Map) {
          throw const Failure(
            'El servidor devolvió una clasificación con formato inválido.',
          );
        }
        classifications.add(
          CampaignClassification.fromJson(Map<dynamic, dynamic>.from(item)),
        );
      }
      return classifications;
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontraron clasificaciones para este punto.',
        includeServerErrorDetails: true,
      );
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error leyendo clasificaciones de campaña: $error');
      throw const Failure('No se pudieron cargar las clasificaciones.');
    }
  }

  Future<List<CampaignHistoryEntryModel>> getCampaignHistory({
    String query = '',
    String periodoAcademico = '',
    String campaignId = '',
    String status = '',
    String collectorId = '',
  }) async {
    try {
      final response = await dio.get(
        CampaignEndpoints.history,
        queryParameters: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (periodoAcademico.trim().isNotEmpty)
            'periodoAcademico': periodoAcademico.trim(),
          if (campaignId.trim().isNotEmpty) 'campanaId': campaignId.trim(),
          if (status.trim().isNotEmpty) 'estado': status.trim(),
          if (collectorId.trim().isNotEmpty) 'recolectorId': collectorId.trim(),
        },
      );
      final entries = _extractList(response.data);
      final parsed = <CampaignHistoryEntryModel>[];
      for (final entry in entries) {
        if (entry is! Map) {
          throw const Failure(
            'El historial contiene una campaña con formato inválido.',
          );
        }
        parsed.add(
          CampaignHistoryEntryModel.fromJson(Map<String, dynamic>.from(entry)),
        );
      }
      return parsed;
    } on DioException catch (e) {
      throw mapDioError(
        e,
        notFoundMessage: 'No se encontró la ruta del historial de campañas.',
      );
    } on Failure {
      rethrow;
    } catch (e) {
      debugPrint('Error parseando historial de campañas: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  /// Acepta una lista directa, un objeto con la lista dentro o un contenedor
  /// anidado como { data: { items: [...] } }.
  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      final map = Map<dynamic, dynamic>.from(data);
      for (final key in const [
        'campanas',
        'campañas',
        'campaigns',
        'data',
        'items',
        'results',
      ]) {
        final value = map[key];
        if (value is List) return value;
        if (value is Map) {
          try {
            return _extractList(value);
          } on Failure {
            // Sigue buscando en caso de que el contenedor no incluya una lista
            // inmediata en la clave esperada.
          }
        }
      }

      for (final value in map.values) {
        if (value is List) return value;
        if (value is Map) {
          try {
            return _extractList(value);
          } on Failure {
            // Continúa buscando en el siguiente valor del mapa.
          }
        }
      }
    }
    throw const Failure('Respuesta inesperada del servidor');
  }
}
