class Failure implements Exception {
  final String message;
  const Failure(this.message);

  @override
  String toString() => message;
}

class CategoryInUseFailure extends Failure {
  const CategoryInUseFailure(super.message);
}

/// El token guardado ya no sirve (venció o fue rechazado por el servidor).
class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure([
    super.message = 'Tu sesión expiró. Inicia sesión con tu contraseña',
  ]);
}

class OfflineOperationQueued extends Failure {
  const OfflineOperationQueued()
    : super(
        'La operación quedó guardada en este dispositivo y está pendiente de envío.',
      );
}
