import 'package:donaty_movil/features/users/data/datasources/user_admin_remote_datasource.dart';
import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';
import 'package:donaty_movil/features/users/domain/repositories/user_admin_repository.dart';

class UserAdminRepositoryImpl implements UserAdminRepository {
  final UserAdminRemoteDataSource remote;

  UserAdminRepositoryImpl(this.remote);

  @override
  Future<List<ManagedUser>> getUsers() => remote.getUsers();

  @override
  Future<List<ManagedUser>> searchCollectors(String query) =>
      remote.searchCollectors(query);

  @override
  Future<UserActionResult> setUserActive({
    required String role,
    required String id,
    required bool active,
  }) {
    return remote.setUserActive(role: role, id: id, active: active);
  }

  @override
  Future<UserActionResult> updateUser({
    required ManagedUser user,
    required String nombre,
    required String apellido,
    required String email,
    required String telefono,
    required String direccion,
    required String role,
  }) {
    return remote.updateUser(
      user: user,
      nombre: nombre,
      apellido: apellido,
      email: email,
      telefono: telefono,
      direccion: direccion,
      role: role,
    );
  }

  @override
  Future<UserActionResult> approveCollector(String id) =>
      remote.approveCollector(id);

  @override
  Future<UserActionResult> rejectCollector(String id) =>
      remote.rejectCollector(id);
}
