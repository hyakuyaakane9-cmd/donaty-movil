import 'package:donaty_movil/core/error/failures.dart';

/// El código escaneado no corresponde a una donación.
class QrInvalidFailure extends Failure {
  const QrInvalidFailure(String message) : super(message);
}

/// El código es válido pero la donación no existe.
class QrNotFoundFailure extends Failure {
  const QrNotFoundFailure(String message) : super(message);
}

/// La donación existe, pero el usuario no tiene permiso sobre ella.
class QrForbiddenFailure extends Failure {
  const QrForbiddenFailure(String message) : super(message);
}
