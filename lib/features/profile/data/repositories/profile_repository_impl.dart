import 'package:donaty_movil/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:donaty_movil/features/profile/domain/entities/profile.dart';
import 'package:donaty_movil/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remote;

  ProfileRepositoryImpl(this.remote);

  @override
  Future<Profile> getProfile(String role) => remote.getProfile(role);

  @override
  Future<Profile> updateProfile(
    String role,
    String id,
    Map<String, String> fields,
  ) {
    return remote.updateProfile(role, id, fields);
  }

  @override
  Future<void> changePassword(
    String role,
    String id,
    String currentPassword,
    String newPassword,
  ) {
    return remote.changePassword(role, id, currentPassword, newPassword);
  }
}
