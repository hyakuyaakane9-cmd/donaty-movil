import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';

class ApiConstants {
  static String get baseUrl {
    final configuredUrl =
        dotenv.env['API_BASE_URL'] ??
        'https://accessible-noell-vibe-u-8b6c6d10.apps.mistral.run';
    return configuredUrl.trim().replaceFirst(RegExp(r'/+$'), '');
  }

  // ⚠️ Confirma estas rutas con tus archivos de rutas de cada rol.
  static String loginPathFor(String role) {
    switch (AppRoles.normalize(role)) {
      case AppRoles.admin:
        return '/api/admin/login';
      case AppRoles.recolector:
        return '/api/recolector/login';
      default:
        return '/api/donante/login';
    }
  }

  static String refreshPathFor(String role) {
    switch (AppRoles.normalize(role)) {
      case AppRoles.admin:
        return '/api/admin/refresh';
      case AppRoles.recolector:
        return '/api/recolector/refresh';
      default:
        return '/api/donante/refresh';
    }
  }

  static String registerPathFor(String role) {
    switch (AppRoles.normalize(role)) {
      case AppRoles.admin:
        return '/api/admin/registro';
      case AppRoles.recolector:
        return '/api/recolector/registro';
      default:
        return '/api/donante/registro';
    }
  }

  static String resendConfirmationPathFor(String role) {
    switch (AppRoles.normalize(role)) {
      case AppRoles.recolector:
        return '/api/recolector/reenviar-confirmacion';
      default:
        return '/api/donante/reenviar-confirmacion';
    }
  }

  // El servidor debe exponer la ruta de Google para cada rol.
  static String googleMobilePathFor(String role) {
    switch (AppRoles.normalize(role)) {
      case AppRoles.admin:
        return '/api/admin/google';
      case AppRoles.recolector:
        return '/api/recolector/google';
      default:
        return '/api/donante/google';
    }
  }

  static const String forgotPasswordPath = '/api/donante/recuperarpassword';

  static String confirmEmailPathFor(String role, String token) {
    final normalizedRole = AppRoles.normalize(role);
    final prefix = normalizedRole == AppRoles.recolector
        ? '/api/recolector'
        : '/api/donante';
    return '$prefix/confirmar/$token';
  }

  // Esta ruta existe en tu app.js (sin prefijo /api).
  static String validateResetTokenPath(String token) =>
      '/donante/recuperarpassword/$token';

  // ⚠️ Confirma esta ruta con tu archivo de rutas de donante.
  static String resetPasswordPath(String token) =>
      '/api/donante/nuevopassword/$token';
}
