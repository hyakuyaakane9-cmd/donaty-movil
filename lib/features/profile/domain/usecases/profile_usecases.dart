import 'package:donaty_movil/features/profile/domain/entities/profile.dart';
import 'package:donaty_movil/features/profile/domain/repositories/profile_repository.dart';

class GetProfileUseCase {
  final ProfileRepository repository;

  GetProfileUseCase(this.repository);

  Future<Profile> call(String role) => repository.getProfile(role);
}

class UpdateProfileUseCase {
  final ProfileRepository repository;

  UpdateProfileUseCase(this.repository);

  Future<Profile> call(String role, String id, Map<String, String> fields) {
    return repository.updateProfile(role, id, fields);
  }
}

class ChangePasswordUseCase {
  final ProfileRepository repository;

  ChangePasswordUseCase(this.repository);

  Future<void> call(
    String role,
    String id,
    String currentPassword,
    String newPassword,
  ) {
    return repository.changePassword(role, id, currentPassword, newPassword);
  }
}
