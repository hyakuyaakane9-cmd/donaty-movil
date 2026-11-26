import 'package:dio/dio.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';

class StatisticsRemoteDataSource {
  final Dio dio;

  StatisticsRemoteDataSource(this.dio);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'La ruta de estadísticas no está disponible.',
      );
    } on Failure {
      rethrow;
    } catch (_) {
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  Future<GeneralStatistics> getGeneral(String period) => _guard(() async {
    final response = await dio.get(
      '/api/admin/dashboard',
      queryParameters: {'period': period},
    );
    if (response.data is! Map) {
      throw const Failure('Respuesta inesperada del servidor');
    }
    return GeneralStatistics.fromJson(
      (response.data as Map).cast<String, dynamic>(),
    );
  });

  Future<CampaignStatistics> getCampaign(String id, String period) =>
      _guard(() async {
        final response = await dio.get(
          '/api/admin/dashboard/campaign/$id',
          queryParameters: {'period': period},
        );
        if (response.data is! Map) {
          throw const Failure('Respuesta inesperada del servidor');
        }
        return CampaignStatistics.fromJson(
          (response.data as Map).cast<String, dynamic>(),
        );
      });
}
