import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/auth/domain/repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository repository;

  LoginUseCase(this.repository);

  Future<User> call(String email, String password, String role) {
    return repository.login(email, password, role);
  }
}
