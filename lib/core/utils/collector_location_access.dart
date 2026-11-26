import 'package:flutter/material.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';

bool collectorLocationAllowsOperations({
  required String geographicState,
  required bool permitsOperation,
}) =>
    geographicState == 'fuera' ||
    (geographicState == 'dentro' && permitsOperation);

Future<bool> ensureCollectorLocationReady(BuildContext context) async {
  try {
    final response = await sl<DioClient>().dio.get(
      '/api/recolectores/ubicacion',
    );
    final data = response.data;
    if (data is! Map || data['estadoGeografico'] is! String) {
      throw const FormatException(
        'El servidor devolvió un estado de ubicación no válido.',
      );
    }

    final state = data['estadoGeografico'] as String;
    if (collectorLocationAllowsOperations(
      geographicState: state,
      permitsOperation: data['permiteOperar'] == true,
    )) {
      if (state == 'fuera') {
        debugPrint(
          'El recolector está fuera del área; la aplicación móvil permite '
          'continuar con la operación.',
        );
      }
      return true;
    }

    final message = switch (state) {
      'fuera' => 'La ubicación está fuera del área autorizada.',
      'desactualizado' =>
        'La ubicación registrada está desactualizada. Registra una nueva lectura GPS.',
      'impreciso' =>
        'La precisión GPS registrada es insuficiente. Vuelve a registrar la ubicación.',
      'inactivo' => 'La cuenta de recolector no está activa.',
      _ =>
        'No hay una ubicación GPS actual registrada. Regístrala desde el botón GPS de la pantalla principal.',
    };
    if (!context.mounted) return false;
    await _showLocationDialog(
      context,
      title: state == 'fuera'
          ? 'Ubicación fuera del área'
          : 'Ubicación requerida',
      message: message,
    );
    return false;
  } on FormatException catch (error) {
    if (!context.mounted) return false;
    await _showLocationDialog(
      context,
      title: 'No se pudo validar la ubicación',
      message: error.message,
    );
    return false;
  } catch (error) {
    debugPrint('Error consultando estado geográfico del recolector: $error');
    if (!context.mounted) return false;
    await _showLocationDialog(
      context,
      title: 'No se pudo validar la ubicación',
      message:
          'El servidor no pudo confirmar tu ubicación. Revisa tu conexión e inténtalo nuevamente.',
    );
    return false;
  }
}

Future<void> _showLocationDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  if (!context.mounted) return;
  await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Entendido'),
        ),
      ],
    ),
  );
}
