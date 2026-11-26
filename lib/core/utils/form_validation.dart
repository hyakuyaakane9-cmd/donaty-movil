import 'package:flutter/material.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';

Future<bool> validateFormWithInfo(
  BuildContext context,
  GlobalKey<FormState> formKey,
) async {
  final form = formKey.currentState;
  if (form == null) {
    throw StateError('No se encontró el formulario que se debe validar.');
  }
  if (form.validate()) return true;

  await AppDialog.info(
    context,
    'Revisa los campos marcados en rojo y corrige los errores antes de continuar.',
    title: 'Revisa la información',
  );
  return false;
}
