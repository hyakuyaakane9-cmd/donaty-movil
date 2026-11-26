import 'package:dio/dio.dart';
import 'package:donaty_movil/core/error/failures.dart';

Failure mapDioError(
  DioException e, {
  String? notFoundMessage,
  bool includeServerErrorDetails = false,
}) {
  if (e.error is Failure) return e.error as Failure;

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
  final errorDetails = data is Map && data['error'] is Map
      ? data['error'] as Map
      : null;
  final serverMessage = data is Map
      ? (data['msg'] ??
                data['message'] ??
                (data['error'] is String ? data['error'] : null) ??
                errorDetails?['message'])
            ?.toString()
      : data is String
      ? _plainTextError(data)
      : null;
  final serverCode = data is Map
      ? (data['code'] ?? data['errorCode'] ?? errorDetails?['code'])?.toString()
      : null;

  if (serverCode == 'VISION_NOT_CONFIGURED') {
    return const Failure(
      'El análisis de imágenes aún no está configurado en el servidor. '
      'Contacta al administrador.',
    );
  }
  if (serverCode == 'VISION_PROVIDER_ERROR' || serverCode == 'VISION_TIMEOUT') {
    return const Failure(
      'El proveedor de análisis no respondió. Intenta de nuevo en unos minutos.',
    );
  }

  if (includeServerErrorDetails && status != null && status >= 500) {
    final details = serverMessage?.trim();
    final fallbackMessage = switch (status) {
      502 => 'El servicio de análisis no está disponible.',
      503 => 'El servicio está temporalmente no disponible.',
      504 => 'El servicio tardó demasiado en responder.',
      _ => 'Intenta más tarde.',
    };
    return Failure(
      'Error del servidor (HTTP $status). '
      '${details == null || details.isEmpty ? fallbackMessage : 'Mensaje: $details'}',
    );
  }

  if (status == 401) {
    return Failure(serverMessage ?? 'Tu sesión expiró. Inicia sesión de nuevo');
  }
  if (status == 403) {
    return Failure(serverMessage ?? 'No tienes permisos para hacer esto');
  }
  if (status == 404) {
    return Failure(serverMessage ?? notFoundMessage ?? 'Recurso no encontrado');
  }
  if (status == 409) {
    return Failure(serverMessage ?? 'Ese dato ya está registrado');
  }
  if (status == 400 || status == 422) {
    return Failure(serverMessage ?? 'Los datos enviados no son válidos');
  }
  if (status == 413) {
    return Failure(
      serverMessage ??
          'La imagen es demasiado grande. El máximo permitido es 5 MB',
    );
  }
  if (status == 415) {
    return Failure(
      serverMessage ??
          'El formato de imagen no es compatible. Usa JPG, PNG o WebP',
    );
  }
  if (status == 429) {
    return Failure(
      serverMessage ??
          'Demasiados intentos, espera un momento e intenta de nuevo',
    );
  }
  if (status == 502) {
    return Failure(
      serverMessage ??
          'El servicio de análisis no está disponible. Intenta más tarde',
    );
  }
  if (status == 503) {
    return Failure(
      serverMessage ??
          'El servicio está temporalmente no disponible. Intenta más tarde',
    );
  }
  if (status == 504) {
    return Failure(
      serverMessage ??
          'El servicio tardó demasiado en responder. Intenta de nuevo',
    );
  }
  if (status != null && status >= 500) {
    return const Failure('Error del servidor, intenta más tarde');
  }
  return Failure(serverMessage ?? 'Ocurrió un error inesperado');
}

String? _plainTextError(dynamic data) {
  if (data is! String) return null;
  final message = data.trim();
  if (message.isEmpty || message.length > 500 || message.startsWith('<')) {
    return null;
  }
  return message;
}
