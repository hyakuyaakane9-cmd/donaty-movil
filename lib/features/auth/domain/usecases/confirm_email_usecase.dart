import 'package:donaty_movil/features/auth/domain/repositories/auth_repository.dart';

class ConfirmEmailUseCase {
  final AuthRepository repository;

  ConfirmEmailUseCase(this.repository);

  /// Devuelve el rol de la cuenta confirmada.
  Future<String> call(String token, {String? role}) =>
      repository.confirmEmail(token, role: role);
}
