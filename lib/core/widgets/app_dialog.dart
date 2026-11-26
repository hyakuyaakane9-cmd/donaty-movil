import 'package:flutter/material.dart';

enum AppDialogType { success, error, info }

class AppDialog {
  AppDialog._();

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    AppDialogType type = AppDialogType.info,
    String buttonText = 'Aceptar',
    bool dismissible = true,
  }) {
    final scheme = Theme.of(context).colorScheme;

    late final IconData icon;
    late final Color color;
    switch (type) {
      case AppDialogType.success:
        icon = Icons.check_circle_outline;
        color = Colors.green;
        break;
      case AppDialogType.error:
        icon = Icons.error_outline;
        color = scheme.error;
        break;
      case AppDialogType.info:
        icon = Icons.info_outline;
        color = scheme.primary;
        break;
    }

    return showDialog<void>(
      context: context,
      barrierDismissible: dismissible,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: Icon(icon, size: 56, color: color),
          title: Text(title, textAlign: TextAlign.center),
          content: Text(message, textAlign: TextAlign.center),
          actionsAlignment: MainAxisAlignment.center,
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: color),
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(buttonText),
              ),
            ),
          ],
        );
      },
    );
  }

  static Future<void> success(
    BuildContext context,
    String message, {
    String title = '¡Listo!',
  }) {
    return show(
      context,
      title: title,
      message: message,
      type: AppDialogType.success,
      dismissible: false,
    );
  }

  static Future<void> error(
    BuildContext context,
    String message, {
    String title = 'Ocurrió un problema',
  }) {
    return show(
      context,
      title: title,
      message: message,
      type: AppDialogType.error,
    );
  }

  static Future<void> info(
    BuildContext context,
    String message, {
    String title = 'Información',
  }) {
    return show(context, title: title, message: message);
  }

  static Future<void> message(
    BuildContext context,
    String message, {
    String title = 'Aviso',
  }) {
    return show(context, title: title, message: message);
  }
}
