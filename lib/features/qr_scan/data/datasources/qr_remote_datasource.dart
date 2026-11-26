import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/constants/qr_endpoints.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/qr_scan/data/models/scanned_donation_model.dart';
import 'package:donaty_movil/features/qr_scan/domain/qr_failures.dart';

class QrRemoteDataSource {
  final Dio dio;

  QrRemoteDataSource(this.dio);

  Future<ScannedDonationModel> lookup(String code) async {
    try {
      final response = await dio.post(QrEndpoints.scan, data: {'codigo': code});
      final data = response.data;
      final envelope = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      final nestedData = envelope['data'];
      final traceEnvelope = nestedData is Map
          ? {...envelope, ...Map<String, dynamic>.from(nestedData)}
          : envelope;
      final json =
          envelope['donacion'] ??
          (nestedData is Map ? nestedData['donacion'] : null);
      if (json is! Map) {
        throw const Failure('Respuesta inesperada del servidor');
      }
      return ScannedDonationModel.fromJson(
        Map<String, dynamic>.from(json),
        envelope: traceEnvelope,
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final data = e.response?.data;
      final message = data is Map<String, dynamic>
          ? (data['msg'] ?? data['message'])?.toString()
          : null;
      final routeNotFound =
          status == 404 &&
          (data is! Map<String, dynamic> ||
              (message ?? '').toLowerCase().contains('cannot '));

      if (routeNotFound) {
        throw Failure(
          'El servidor no encontró la ruta '
          '${e.requestOptions.method} ${e.requestOptions.uri.path}. '
          'La app intenta acceder a ${QrEndpoints.scan}; verifica que esa ruta '
          'esté disponible.',
        );
      }

      if (status == 400 && data is Map<String, dynamic>) {
        throw QrInvalidFailure(message ?? 'El código QR no es válido');
      }
      if (status == 403 && data is Map<String, dynamic>) {
        throw QrForbiddenFailure(
          message ?? 'Acceso no autorizado: no puedes consultar esta donación',
        );
      }
      if (status == 404 && data is Map<String, dynamic>) {
        throw QrNotFoundFailure(message ?? 'La donación no existe');
      }
      throw mapDioError(
        e,
        notFoundMessage:
            'No se encontró la ruta del escáner QR. Revisa qr_endpoints.dart',
      );
    } on Failure {
      rethrow;
    } catch (e) {
      debugPrint('Error consultando el QR: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }
}
