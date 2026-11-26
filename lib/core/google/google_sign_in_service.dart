import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:donaty_movil/core/constants/google_constants.dart';
import 'package:donaty_movil/core/error/failures.dart';

class GoogleSignInService {
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: GoogleConstants.serverClientId,
    );
    _initialized = true;
  }

  /// Devuelve el idToken de Google, o null si la persona canceló.
  Future<String?> getIdToken() async {
    if (GoogleConstants.serverClientId.startsWith('PEGA_AQUI')) {
      throw const Failure(
        'Falta configurar el Web Client ID de Google en google_constants.dart',
      );
    }

    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const Failure(
          'Google no devolvió un token válido. Revisa la configuración de OAuth',
        );
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      debugPrint('Google Sign-In: ${e.code} ${e.description}');
      throw const Failure(
        'No se pudo iniciar sesión con Google. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
  }
}
