import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';

abstract class UserAdminRepository {
  Future<List<ManagedUser>> getUsers();
  Future<List<ManagedUser>> searchCollectors(String query);

  Future<UserActionResult> setUserActive({
    required String role,
    required String id,
    required bool active,
  });

  Future<UserActionResult> updateUser({
    required ManagedUser user,
    required String nombre,
    required String apellido,
    required String email,
    required String telefono,
    required String direccion,
    required String role,
  });

  Future<UserActionResult> approveCollector(String id);

  Future<UserActionResult> rejectCollector(String id);
}
