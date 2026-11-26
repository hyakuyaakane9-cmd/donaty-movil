import 'package:donaty_movil/features/profile/domain/entities/profile.dart';

abstract class ProfileRepository {
  Future<Profile> getProfile(String role);

  Future<Profile> updateProfile(
    String role,
    String id,
    Map<String, String> fields,
  );

  Future<void> changePassword(
    String role,
    String id,
    String currentPassword,
    String newPassword,
  );
}
