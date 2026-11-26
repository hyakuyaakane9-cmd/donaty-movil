import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/constants/donation_admin_endpoints.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donation_admin/data/models/donation_admin_models.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';

class DonationAdminRemoteDataSource {
  final Dio dio;

  DonationAdminRemoteDataSource(this.dio);

  Future<T> _guard<T>(
    Future<T> Function() action, {
    required String notFoundMessage,
  }) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw mapDioError(e, notFoundMessage: notFoundMessage);
    } on Failure {
      rethrow;
    } catch (e) {
      debugPrint('Error en asignación de donaciones: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  List<dynamic> _extractList(dynamic data, List<String> keys) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      for (final key in keys) {
        final value = data[key];
        if (value is List) return value;
      }
    }
    throw const Failure('Respuesta inesperada del servidor');
  }

  Future<List<AdminDonationModel>> getDonations() {
    return _guard(
      () async {
        final response = await dio.get(DonationAdminEndpoints.list);
        return _extractList(response.data, ['items', 'donaciones'])
            .whereType<Map<String, dynamic>>()
            .map(AdminDonationModel.fromJson)
            .toList();
      },
      notFoundMessage:
          'No se encontró la ruta de donaciones. Revisa donation_admin_endpoints.dart',
    );
  }

  Future<List<AssignableCollectorModel>> getAssignableCollectors() {
    return _guard(() async {
      final response = await dio.get(DonationAdminEndpoints.collectors);
      return _extractList(response.data, ['recolectores', 'items'])
          .whereType<Map<String, dynamic>>()
          .map(AssignableCollectorModel.fromJson)
          .toList();
    }, notFoundMessage: 'No se encontró la ruta de recolectores disponibles');
  }

  Future<AssignResult> assign({
    required String donationId,
    required String collectorId,
  }) {
    return _guard(() async {
      final response = await dio.patch(
        DonationAdminEndpoints.assign(donationId),
        data: {'recolector': collectorId},
      );
      final data = response.data;
      final message = data is Map<String, dynamic> && data['msg'] != null
          ? data['msg'].toString()
          : 'Donación asignada correctamente';
      return AssignResult(message);
    }, notFoundMessage: 'No se encontró la donación o la ruta para asignarla');
  }
}
