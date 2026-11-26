import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/constants/profile_endpoints.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/profile/data/models/profile_model.dart';

class ProfileRemoteDataSource {
  final Dio dio;

  ProfileRemoteDataSource(this.dio);

  Future<ProfileModel> getProfile(String role) async {
    final endpoints = ProfileEndpoints.forRole(role);

    try {
      final response = await dio.get(endpoints.perfil);
      return ProfileModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioError(
        e,
        notFoundMessage:
            'No se encontró la ruta del perfil. Revisa profile_endpoints.dart',
      );
    } catch (e) {
      debugPrint('Error parseando perfil: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  Future<ProfileModel> updateProfile(
    String role,
    String id,
    Map<String, String> fields,
  ) async {
    final endpoints = ProfileEndpoints.forRole(role);

    try {
      final response = await dio.put(
        endpoints.actualizarPerfil(id),
        data: fields,
      );

      return ProfileModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioError(
        e,
        notFoundMessage:
            'No se pudo actualizar el perfil. Revisa profile_endpoints.dart',
      );
    } catch (e) {
      debugPrint('Error parseando respuesta de actualización: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  Future<void> changePassword(
    String role,
    String id,
    String currentPassword,
    String newPassword,
  ) async {
    final endpoints = ProfileEndpoints.forRole(role);

    try {
      await dio.put(
        endpoints.actualizarPassword(id),
        data: {'passwordactual': currentPassword, 'passwordnuevo': newPassword},
      );
    } on DioException catch (e) {
      throw mapDioError(
        e,
        notFoundMessage:
            'No se pudo cambiar la contraseña. Revisa la conexión e inténtalo otra vez.',
      );
    } catch (e) {
      debugPrint('Error en changePassword: $e');
      throw const Failure('Ocurrió un error inesperado');
    }
  }
}
