import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:donaty_movil/core/navigation/app_navigator.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/auth/presentation/pages/confirm_email_page.dart';
import 'package:donaty_movil/features/auth/presentation/pages/reset_password_page.dart';

/// Escucha los enlaces donaty://confirmar?token=... y donaty://recuperar?token=...
/// tanto con la app cerrada (enlace inicial) como abierta (stream).
class DeepLinkService {
  static const String _scheme = 'donaty';
  static final RegExp _tokenRegex = RegExp(r'^[A-Fa-f0-9]{32}$');

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _subscription;
  String? _lastKey;
  DateTime? _lastAt;

  Future<void> init() async {
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) _handle(initial);
    } catch (e) {
      debugPrint('No se pudo leer el enlace inicial: $e');
    }

    _subscription = _appLinks.uriLinkStream.listen(
      _handle,
      onError: (Object e) => debugPrint('Error en el stream de enlaces: $e'),
    );
  }

  void dispose() {
    _subscription?.cancel();
  }

  void _handle(Uri uri) {
    if (uri.scheme != _scheme) return;

    final action = uri.host;
    if (action != 'confirmar' && action != 'recuperar') return;

    final token = uri.queryParameters['token'] ?? '';

    // Evita procesar dos veces el mismo enlace (inicial + stream).
    final key = '$action:$token';
    final now = DateTime.now();
    if (_lastKey == key &&
        _lastAt != null &&
        now.difference(_lastAt!) < const Duration(seconds: 2)) {
      return;
    }
    _lastKey = key;
    _lastAt = now;

    final navigator = appNavigatorKey.currentState;
    final context = appNavigatorKey.currentContext;
    if (navigator == null || context == null) return;

    // El token nunca se imprime en consola.
    if (!_tokenRegex.hasMatch(token)) {
      AppDialog.error(
        context,
        'El enlace no es válido. Solicita uno nuevo desde la app.',
        title: 'Enlace no válido',
      );
      return;
    }

    if (action == 'confirmar') {
      final role = uri.queryParameters['rol'] ?? uri.queryParameters['role'];
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ConfirmEmailPage(token: token, role: role),
        ),
      );
    } else {
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ResetPasswordPage(token: token),
        ),
      );
    }
  }
}
