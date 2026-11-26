import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/api_constants.dart';
import 'package:donaty_movil/core/constants/profile_endpoints.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/auth/data/models/auth_response_model.dart';

class AuthRemoteDataSource {
  final Dio dio;

  AuthRemoteDataSource(this.dio);

  Future<AuthResponseModel> login(
    String email,
    String password,
    String role,
  ) async {
    try {
      final response = await dio.post(
        ApiConstants.loginPathFor(role),
        data: {'email': email, 'password': password},
      );
      return AuthResponseModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapLoginError(e, role);
    } catch (e) {
      debugPrint('Error parseando respuesta de login: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  Future<AuthResponseModel> googleLogin(String idToken, String role) async {
    try {
      final response = await dio.post(
        ApiConstants.googleMobilePathFor(role),
        data: {'idToken': idToken, 'rol': role},
      );
      return AuthResponseModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapError(
        e,
        notFoundMessage:
            'Ruta de Google no encontrada. '
            'Revisa googleMobilePath en api_constants.dart',
      );
    } catch (e) {
      debugPrint('Error parseando respuesta de Google: $e');
      throw const Failure('Respuesta inesperada del servidor');
    }
  }

  /// Comprueba que el token guardado siga siendo válido.
  Future<void> validateSession(String role) async {
    try {
      await dio.get(ProfileEndpoints.forRole(role).perfil);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        throw const SessionExpiredFailure();
      }
      throw _mapError(
        e,
        notFoundMessage:
            'No se pudo validar tu sesión. '
            'Revisa profile_endpoints.dart',
      );
    }
  }

  Future<void> register({
    required String nombre,
    required String apellido,
    required String direccion,
    required String telefono,
    required String email,
    required String password,
    required String rol,
    String? ciudad,
    String? sector,
    String? fechaNacimiento,
    String? universidad,
    String? carrera,
    String? semestre,
    bool? perteneceAsociacion,
    String? asociacionEstudiantil,
    String? cargoAsociacion,
    bool aceptaTerminos = false,
    bool aceptaPrivacidad = false,
  }) async {
    try {
      final payload = <String, dynamic>{
        'nombre': nombre,
        'apellido': apellido,
        'telefono': telefono,
        'email': email,
        'password': password,
        'origen': 'movil',
        'aceptaTerminos': aceptaTerminos,
        'aceptaPrivacidad': aceptaPrivacidad,
      };
      final trimmedAddress = direccion.trim();
      if (trimmedAddress.isNotEmpty) payload['direccion'] = trimmedAddress;
      final optionalFields = <String, String?>{
        'ciudad': ciudad,
        'sector': sector,
        'fechaNacimiento': fechaNacimiento,
        'universidad': universidad,
        'carrera': carrera,
        'semestre': semestre,
        'asociacionEstudiantil': asociacionEstudiantil,
        'cargoAsociacion': cargoAsociacion,
      };
      for (final entry in optionalFields.entries) {
        final value = entry.value?.trim();
        if (value != null && value.isNotEmpty) payload[entry.key] = value;
      }
      if (perteneceAsociacion != null) {
        payload['perteneceAsociacion'] = perteneceAsociacion;
      }
      await dio.post(
        ApiConstants.registerPathFor(rol),
        data: payload,
        options: Options(receiveTimeout: const Duration(seconds: 30)),
      );
    } on DioException catch (e) {
      throw _mapError(
        e,
        notFoundMessage:
            'Ruta de registro no encontrada. '
            'Revisa registerPathFor en api_constants.dart',
      );
    } catch (e) {
      debugPrint('Error en register: $e');
      throw const Failure('Ocurrió un error inesperado');
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await dio.post(
        ApiConstants.forgotPasswordPath,
        data: {'email': email, 'origen': 'movil'},
        options: Options(receiveTimeout: const Duration(seconds: 30)),
      );
    } on DioException catch (e) {
      throw _mapError(
        e,
        notFoundMessage:
            'El correo no está registrado o la ruta no existe. '
            'Revisa forgotPasswordPath en api_constants.dart',
      );
    } catch (e) {
      debugPrint('Error en forgotPassword: $e');
      throw const Failure('Ocurrió un error inesperado');
    }
  }

  Future<String> resendConfirmation({
    required String email,
    required String role,
  }) async {
    try {
      final response = await dio.post(
        ApiConstants.resendConfirmationPathFor(role),
        data: {'email': email.trim().toLowerCase(), 'origen': 'movil'},
      );
      final body = response.data;
      return body is Map<String, dynamic> && body['msg'] != null
          ? body['msg'].toString()
          : 'Si existe una cuenta pendiente con ese correo, enviaremos un enlace de confirmación';
    } on DioException catch (error) {
      throw _mapError(
        error,
        notFoundMessage:
            'No se encontró la ruta para reenviar la confirmación.',
      );
    } catch (error) {
      debugPrint('Error reenviando correo de confirmación: $error');
      throw const Failure('No se pudo reenviar el correo de confirmación.');
    }
  }

  Future<String> confirmEmail(String token, {String? role}) async {
    if (role != null && role.trim().isNotEmpty) {
      try {
        return await _confirmEmailForRole(token, role);
      } on DioException catch (e) {
        throw _mapConfirmEmailError(e);
      }
    }

    try {
      return await _confirmEmailForRole(token, AppRoles.donante);
    } on DioException catch (e) {
      if (e.response?.statusCode != 400 && e.response?.statusCode != 404) {
        throw _mapError(
          e,
          notFoundMessage: 'El enlace no es válido o ya fue utilizado',
          overrides: const {
            400: 'El enlace no es válido.',
            404:
                'El enlace no es válido o ya fue utilizado. '
                'Si ya confirmaste tu cuenta, inicia sesión.',
            410: 'El enlace expiró. Solicita uno nuevo.',
          },
        );
      }
      try {
        return await _confirmEmailForRole(token, AppRoles.recolector);
      } on DioException catch (collectorError) {
        throw _mapConfirmEmailError(collectorError);
      }
    }
  }

  Failure _mapConfirmEmailError(DioException e) => _mapError(
    e,
    notFoundMessage: 'El enlace no es válido o ya fue utilizado',
    overrides: const {
      400: 'El enlace no es válido.',
      404:
          'El enlace no es válido o ya fue utilizado. '
          'Si ya confirmaste tu cuenta, inicia sesión.',
      410: 'El enlace expiró. Solicita uno nuevo.',
    },
  );

  Future<String> _confirmEmailForRole(String token, String role) async {
    try {
      final response = await dio.get(
        ApiConstants.confirmEmailPathFor(role, token),
      );
      final data = response.data;
      final returnedRole = data is Map<String, dynamic>
          ? (data['rol'] ?? data['role'] ?? '').toString()
          : '';
      return returnedRole.isEmpty ? role : returnedRole;
    } catch (e) {
      debugPrint('Error en confirmEmail: $e');
      throw const Failure('Ocurrió un error inesperado');
    }
  }

  Future<void> validateResetToken(String token) async {
    try {
      await dio.get(ApiConstants.validateResetTokenPath(token));
    } on DioException catch (e) {
      throw _mapError(
        e,
        notFoundMessage: 'El enlace no es válido o ya fue utilizado',
        overrides: const {
          400: 'El enlace no es válido.',
          404: 'El enlace no es válido o ya fue utilizado. Solicita uno nuevo.',
          410:
              'El enlace expiró. Solicita uno nuevo desde '
              '"¿Olvidaste tu contraseña?".',
        },
      );
    } catch (e) {
      debugPrint('Error en validateResetToken: $e');
      throw const Failure('Ocurrió un error inesperado');
    }
  }

  Future<void> resetPassword({
    required String token,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      await dio.post(
        ApiConstants.resetPasswordPath(token),
        data: {'password': password, 'confirmpassword': confirmPassword},
      );
    } on DioException catch (e) {
      throw _mapError(
        e,
        notFoundMessage:
            'No se pudo restablecer la contraseña. '
            'Revisa resetPasswordPath en api_constants.dart',
        overrides: const {
          404: 'El enlace ya no es válido. Solicita uno nuevo.',
          410:
              'El enlace expiró. Solicita uno nuevo desde '
              '"¿Olvidaste tu contraseña?".',
        },
      );
    } catch (e) {
      debugPrint('Error en resetPassword: $e');
      throw const Failure('Ocurrió un error inesperado');
    }
  }

  Failure _mapError(
    DioException e, {
    required String notFoundMessage,
    Map<int, String> overrides = const {},
  }) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const Failure('El servidor tardó demasiado en responder');
      case DioExceptionType.connectionError:
        return const Failure(
          'No se pudo conectar. Revisa tu conexión a internet e inténtalo otra vez.',
        );
      default:
        break;
    }

    final status = e.response?.statusCode;
    if (status != null && overrides.containsKey(status)) {
      return Failure(overrides[status]!);
    }

    final data = e.response?.data;
    final serverMessage = data is Map<String, dynamic>
        ? (data['msg'] ?? data['message'] ?? data['error'])?.toString()
        : null;

    final pendingMessage = serverMessage?.toLowerCase() ?? '';
    if (pendingMessage.contains('pendiente') ||
        pendingMessage.contains('aprobaci') ||
        pendingMessage.contains('esperando')) {
      return const Failure(
        'Tu cuenta de recolector está esperando la aprobación del administrador.',
      );
    }

    if (status == 404) {
      return Failure(serverMessage ?? notFoundMessage);
    }
    if (status == 409) {
      return Failure(serverMessage ?? 'Ese correo ya está registrado');
    }
    if (status == 410) {
      return Failure(serverMessage ?? 'El enlace expiró');
    }
    if (status == 400 || status == 401 || status == 403 || status == 422) {
      return Failure(serverMessage ?? 'Datos incorrectos');
    }
    if (status == 429) {
      return Failure(
        serverMessage ??
            'Demasiados intentos, espera un momento e intenta de nuevo',
      );
    }
    if (status != null && status >= 500) {
      // No mostramos el mensaje interno del servidor al usuario.
      return const Failure('Error del servidor, intenta más tarde');
    }
    return Failure(serverMessage ?? 'Ocurrió un error inesperado');
  }

  Failure _mapLoginError(DioException e, String role) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const Failure('El servidor tardó demasiado en responder');
      case DioExceptionType.connectionError:
        return const Failure(
          'No se pudo conectar. Revisa tu conexión a internet e inténtalo otra vez.',
        );
      default:
        break;
    }

    final status = e.response?.statusCode;
    final data = e.response?.data;
    final serverMessage = data is Map<String, dynamic>
        ? (data['msg'] ?? data['message'] ?? data['error'])?.toString()
        : null;

    final normalizedMessage = serverMessage?.toLowerCase() ?? '';
    if (normalizedMessage.contains('desactivad') ||
        normalizedMessage.contains('inactiv') ||
        normalizedMessage.contains('disabled') ||
        normalizedMessage.contains('inactive')) {
      return const Failure(
        'Esta cuenta ha sido desactivada y no puede iniciar sesión. '
        'Contacta al administrador de Donaty para solicitar la reactivación.',
      );
    }
    if (normalizedMessage.contains('pendiente') ||
        normalizedMessage.contains('aprobaci') ||
        normalizedMessage.contains('esperando') ||
        normalizedMessage.contains('no ha sido aprobada') ||
        normalizedMessage.contains('sin aprobar')) {
      return const Failure(
        'Tu correo ya fue confirmado. Tu cuenta de recolector está esperando '
        'la aprobación del administrador.',
      );
    }

    if (status == 404 && AppRoles.normalize(role) == AppRoles.admin) {
      return Failure(
        serverMessage ??
            'No se encontró la ruta de inicio de sesión del administrador. '
                'Revisa la configuración e inténtalo más tarde.',
      );
    }
    if (status == 401 || status == 403 || status == 404) {
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return Failure(serverMessage);
      }
      return Failure(
        'Datos incorrectos para el rol $role. Verifica el correo, la '
        'contraseña y el rol seleccionado.',
      );
    }
    if (status == 429) {
      return Failure(
        serverMessage ??
            'Demasiados intentos, espera un momento e intenta de nuevo',
      );
    }
    return Failure(
      serverMessage ?? 'No se pudo iniciar sesión. Intenta nuevamente',
    );
  }
}
