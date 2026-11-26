import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/constants/admin_history_endpoints.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';

class AdminHistoryPageResult {
  final List<Map<String, dynamic>> items;
  final int total;
  final int page;
  final int totalPages;

  const AdminHistoryPageResult({
    required this.items,
    required this.total,
    required this.page,
    required this.totalPages,
  });

  factory AdminHistoryPageResult.fromJson(dynamic value) {
    if (value is! Map) {
      throw const Failure('La respuesta del historial no es válida.');
    }
    final rawItems = value['items'];
    if (rawItems is! List) {
      throw const Failure('La lista del historial no es válida.');
    }
    return AdminHistoryPageResult(
      items: rawItems
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(),
      total: _asInt(value['total']),
      page: _asInt(value['page'], fallback: 1),
      totalPages: _asInt(value['totalPages']),
    );
  }
}

class AdminHistoryRemoteDataSource {
  final Dio _dio;

  AdminHistoryRemoteDataSource(this._dio);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      throw mapDioError(error);
    } on Failure {
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Error consultando el historial administrativo: $error');
      debugPrintStack(stackTrace: stackTrace);
      throw const Failure('No se pudo cargar el historial.');
    }
  }

  Future<AdminHistoryPageResult> getCollectors(Map<String, dynamic> filters) =>
      _guard(() async {
        final response = await _dio.get(
          AdminHistoryEndpoints.collectors,
          queryParameters: filters,
        );
        return AdminHistoryPageResult.fromJson(response.data);
      });

  Future<AdminHistoryPageResult> getDonors(Map<String, dynamic> filters) =>
      _guard(() async {
        final response = await _dio.get(
          AdminHistoryEndpoints.donors,
          queryParameters: filters,
        );
        return AdminHistoryPageResult.fromJson(response.data);
      });

  Future<Map<String, dynamic>> getCollectorDetail(
    String collectorId, {
    int page = 1,
  }) => _guard(() async {
    final response = await _dio.get(
      AdminHistoryEndpoints.collectorDetail(collectorId),
      queryParameters: {'page': page, 'limit': 20},
    );
    return _asMap(response.data, 'El detalle del recolector no es válido.');
  });

  Future<List<Map<String, dynamic>>> getCollectorCampaignDonations({
    required String collectorId,
    required String campaignId,
  }) async {
    final firstPage = await getCollectorDetail(collectorId);
    final firstDonationData = firstPage['donaciones'];
    if (firstDonationData is! Map || firstDonationData['items'] is! List) {
      throw const Failure(
        'La respuesta no contiene las donaciones del recolector.',
      );
    }

    final totalPages = _asInt(firstDonationData['totalPages'], fallback: 1);
    final matchingDonations = <Map<String, dynamic>>[];

    void addCampaignMatches(dynamic rawItems) {
      if (rawItems is! List) return;
      for (final rawItem in rawItems.whereType<Map>()) {
        final item = Map<String, dynamic>.from(rawItem);
        final campaign = item['campana'];
        final itemCampaignId = campaign is Map
            ? (campaign['_id'] ?? campaign['id'])?.toString()
            : campaign?.toString();
        if (itemCampaignId == campaignId) matchingDonations.add(item);
      }
    }

    addCampaignMatches(firstDonationData['items']);
    for (var page = 2; page <= totalPages; page++) {
      final response = await getCollectorDetail(collectorId, page: page);
      final donationData = response['donaciones'];
      if (donationData is! Map || donationData['items'] is! List) {
        throw const Failure(
          'No se pudieron leer todas las donaciones del recolector.',
        );
      }
      addCampaignMatches(donationData['items']);
    }

    return matchingDonations;
  }

  Future<Map<String, dynamic>> getDonorDetail(String donorId) =>
      _guard(() async {
        final response = await _dio.get(
          AdminHistoryEndpoints.donorDetail(donorId),
        );
        return _asMap(response.data, 'El detalle del donante no es válido.');
      });

  Future<AdminHistoryPageResult> getDonorCampaignDonations({
    required String donorId,
    required String campaignId,
    required int page,
    required Map<String, dynamic> filters,
  }) => _guard(() async {
    final response = await _dio.get(
      AdminHistoryEndpoints.donorCampaignDonations(donorId, campaignId),
      queryParameters: {'page': page, 'limit': 20, ...filters},
    );
    return AdminHistoryPageResult.fromJson(response.data);
  });

  Future<Map<String, dynamic>> getDonationTrace(String donationId) =>
      _guard(() async {
        final response = await _dio.get(
          AdminHistoryEndpoints.donationTrace(donationId),
        );
        return _asMap(
          response.data,
          'La trazabilidad de la donación no es válida.',
        );
      });
}

Map<String, dynamic> _asMap(dynamic value, String message) {
  if (value is! Map) throw Failure(message);
  return Map<String, dynamic>.from(value);
}

int _asInt(dynamic value, {int fallback = 0}) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? fallback;
