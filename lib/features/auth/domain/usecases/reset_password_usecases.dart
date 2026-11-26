import 'package:donaty_movil/features/auth/domain/repositories/auth_repository.dart';

class ValidateResetTokenUseCase {
  final AuthRepository repository;

  ValidateResetTokenUseCase(this.repository);

  Future<void> call(String token) => repository.validateResetToken(token);
}

class ResetPasswordUseCase {
  final AuthRepository repository;

  ResetPasswordUseCase(this.repository);

  Future<void> call({
    required String token,
    required String password,
    required String confirmPassword,
  }) {
    return repository.resetPassword(
      token: token,
      password: password,
      confirmPassword: confirmPassword,
    );
  }
}
