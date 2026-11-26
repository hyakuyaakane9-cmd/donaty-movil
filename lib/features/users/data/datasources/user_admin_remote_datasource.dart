import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/constants/admin_endpoints.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/users/data/models/managed_user_model.dart';
import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';

class UserAdminRemoteDataSource {
  final Dio dio;

  UserAdminRemoteDataSource(this.dio);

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
      debugPrint('Error en gestión de usuarios: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  Future<List<ManagedUserModel>> getUsers() {
    return _guard(
      () async {
        final response = await dio.get(AdminEndpoints.users);
        final data = response.data;
        final list = data is List
            ? data
            : (data is Map<String, dynamic>
                  ? (data['usuarios'] ?? data['data'])
                  : null);
        if (list is! List) {
          throw const Failure('Respuesta inesperada del servidor');
        }
        return list
            .whereType<Map<String, dynamic>>()
            .map(ManagedUserModel.fromJson)
            .toList();
      },
      notFoundMessage:
          'No se encontró la ruta de usuarios. Revisa admin_endpoints.dart',
    );
  }

  Future<List<ManagedUserModel>> searchCollectors(String query) {
    return _guard(() async {
      final response = await dio.get(
        AdminEndpoints.collectorSearch,
        queryParameters: {'q': query.trim()},
      );
      final data = response.data;
      final list = data is List
          ? data
          : data is Map
          ? data['recolectores'] ?? data['items'] ?? data['data']
          : null;
      if (list is! List) {
        throw const Failure('Respuesta inesperada del servidor');
      }
      return list
          .whereType<Map>()
          .map(
            (item) =>
                ManagedUserModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    }, notFoundMessage: 'No se encontró la ruta de búsqueda de recolectores.');
  }

  Future<UserActionResult> setUserActive({
    required String role,
    required String id,
    required bool active,
  }) {
    return _guard(() async {
      final response = await dio.patch(
        AdminEndpoints.userStatus(role, id),
        data: {'activo': active},
      );
      return _parseAction(
        response.data,
        active ? 'Usuario activado' : 'Usuario desactivado',
      );
    }, notFoundMessage: 'No se encontró el usuario o la ruta de estado');
  }

  Future<UserActionResult> updateUser({
    required ManagedUser user,
    required String nombre,
    required String apellido,
    required String email,
    required String telefono,
    required String direccion,
    required String role,
  }) {
    return _guard(() async {
      final response = await dio.put(
        AdminEndpoints.updateUser(user.role, user.id),
        data: {
          'nombre': nombre.trim(),
          'apellido': apellido.trim(),
          'email': email.trim(),
          'telefono': telefono.trim(),
          'direccion': direccion.trim(),
          'rol': role,
        },
      );
      return _parseAction(response.data, 'Datos del usuario actualizados');
    }, notFoundMessage: 'No se encontró el usuario o la ruta de actualización');
  }

  Future<UserActionResult> approveCollector(String id) {
    return _guard(() async {
      final response = await dio.patch(
        AdminEndpoints.approveCollector(id),
        data: {'aprobado': true},
      );
      return _parseAction(response.data, 'Recolector aprobado');
    }, notFoundMessage: 'No se encontró el recolector');
  }

  Future<UserActionResult> rejectCollector(String id) {
    return _guard(() async {
      final response = await dio.patch(
        AdminEndpoints.rejectCollector(id),
        data: {'aprobado': false},
      );
      return _parseAction(response.data, 'Recolector rechazado');
    }, notFoundMessage: 'No se encontró el recolector');
  }

  UserActionResult _parseAction(dynamic data, String fallbackMessage) {
    if (data is! Map<String, dynamic>) {
      throw const Failure('Respuesta inesperada del servidor');
    }
    final userJson = data['usuario'] ?? data['recolector'];
    if (userJson is! Map<String, dynamic>) {
      throw const Failure('Respuesta inesperada del servidor');
    }
    return UserActionResult(
      user: ManagedUserModel.fromJson(userJson),
      message: (data['msg'] ?? fallbackMessage).toString(),
    );
  }
}
