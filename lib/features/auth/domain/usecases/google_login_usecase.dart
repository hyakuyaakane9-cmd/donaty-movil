import 'package:donaty_movil/core/google/google_sign_in_service.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/auth/domain/repositories/auth_repository.dart';

class GoogleLoginUseCase {
  final AuthRepository repository;
  final GoogleSignInService googleSignInService;

  GoogleLoginUseCase(this.repository, this.googleSignInService);

  Future<User?> call(String role) async {
    final idToken = await googleSignInService.getIdToken();
    if (idToken == null) return null;
    final user = await repository.loginWithGoogle(idToken, role);
    return user;
  }
}
