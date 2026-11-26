import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';

void main() {
  test('preserves the message and code from nested API errors', () {
    final request = RequestOptions(path: '/api/donacion/analizar-imagen');
    final error = DioException(
      requestOptions: request,
      response: Response(
        requestOptions: request,
        statusCode: 400,
        data: {
          'error': {
            'code': 'CATEGORY_NOT_FOUND',
            'message': 'La categoría no pertenece a la campaña activa',
          },
        },
      ),
    );

    expect(
      mapDioError(error).message,
      'La categoría no pertenece a la campaña activa',
    );
  });

  test('maps nested analysis error codes to their user-facing message', () {
    final request = RequestOptions(path: '/api/donacion/analizar-imagen');
    final error = DioException(
      requestOptions: request,
      response: Response(
        requestOptions: request,
        statusCode: 503,
        data: {
          'error': {
            'code': 'VISION_NOT_CONFIGURED',
            'message': 'El proveedor no está configurado',
          },
        },
      ),
    );

    expect(
      mapDioError(error).message,
      'El análisis de imágenes aún no está configurado en el servidor. '
      'Contacta al administrador.',
    );
  });

  test('preserves a plain-text server error with its HTTP status', () {
    final request = RequestOptions(path: '/api/campanas');
    final error = DioException(
      requestOptions: request,
      response: Response(
        requestOptions: request,
        statusCode: 500,
        data: 'Error inesperado del servidor',
      ),
    );

    expect(
      mapDioError(error, includeServerErrorDetails: true).message,
      'Error del servidor (HTTP 500). '
      'Mensaje: Error inesperado del servidor',
    );
  });

  test(
    'includes HTTP status and server message when diagnostics are enabled',
    () {
      final request = RequestOptions(path: '/api/campanas');
      final error = DioException(
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 500,
          data: {
            'error': {'message': 'Fallo al guardar la campaña'},
          },
        ),
      );

      expect(
        mapDioError(error, includeServerErrorDetails: true).message,
        'Error del servidor (HTTP 500). Mensaje: Fallo al guardar la campaña',
      );
      expect(
        mapDioError(error).message,
        'Error del servidor, intenta más tarde',
      );
    },
  );
}
