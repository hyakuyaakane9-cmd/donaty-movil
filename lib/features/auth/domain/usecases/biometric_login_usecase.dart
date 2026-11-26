import 'package:donaty_movil/core/biometric/biometric_service.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/auth/domain/repositories/auth_repository.dart';

class BiometricLoginUseCase {
  final AuthRepository repository;
  final BiometricService biometricService;

  BiometricLoginUseCase(this.repository, this.biometricService);

  /// Devuelve null si la persona canceló la huella.
  Future<User?> call(String role, {String? email}) async {
    final reason = await biometricService.unavailableReason();
    if (reason != null) throw Failure(reason);

    final session = await biometricService
        .readSessionsForRole(role)
        .then(
          (sessions) => email == null
              ? sessions.firstOrNull
              : sessions
                    .where(
                      (item) =>
                          item.user.email.toLowerCase() == email.toLowerCase(),
                    )
                    .firstOrNull,
        );
    if (session == null) {
      throw const Failure(
        'No hay una sesión biométrica para este rol. Inicia sesión con tu '
        'correo y contraseña en este rol y activa el ingreso biométrico.',
      );
    }

    final confirmed = await biometricService.authenticate(
      'Confirma tu identidad para ingresar a Donaty',
    );
    if (!confirmed) return null;

    try {
      await repository.restoreSession(
        token: session.token,
        refreshToken: session.refreshToken,
        role: session.user.role,
        user: session.user,
      );
      await biometricService.refreshEnrolledSession(session.user);
    } on SessionExpiredFailure {
      await biometricService.clearSession(
        role: session.user.role,
        email: session.user.email,
      );
      throw const Failure(
        'La sesión biométrica venció y se eliminó. Inicia sesión con tu correo '
        'y contraseña para volver a activar el acceso con huella.',
      );
    } on Failure {
      rethrow;
    }
    return session.user;
  }
}
