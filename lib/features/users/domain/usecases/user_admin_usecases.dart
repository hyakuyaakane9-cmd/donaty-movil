import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';
import 'package:donaty_movil/features/users/domain/repositories/user_admin_repository.dart';

class GetManagedUsersUseCase {
  final UserAdminRepository repository;

  GetManagedUsersUseCase(this.repository);

  Future<List<ManagedUser>> call() => repository.getUsers();
}

class SearchCollectorsUseCase {
  final UserAdminRepository repository;

  SearchCollectorsUseCase(this.repository);

  Future<List<ManagedUser>> call(String query) =>
      repository.searchCollectors(query);
}

class SetUserActiveUseCase {
  final UserAdminRepository repository;

  SetUserActiveUseCase(this.repository);

  Future<UserActionResult> call({
    required String role,
    required String id,
    required bool active,
  }) {
    return repository.setUserActive(role: role, id: id, active: active);
  }
}

class UpdateManagedUserUseCase {
  final UserAdminRepository repository;

  UpdateManagedUserUseCase(this.repository);

  Future<UserActionResult> call({
    required ManagedUser user,
    required String nombre,
    required String apellido,
    required String email,
    required String telefono,
    required String direccion,
    required String role,
  }) {
    return repository.updateUser(
      user: user,
      nombre: nombre,
      apellido: apellido,
      email: email,
      telefono: telefono,
      direccion: direccion,
      role: role,
    );
  }
}

class DecideCollectorUseCase {
  final UserAdminRepository repository;

  DecideCollectorUseCase(this.repository);

  Future<UserActionResult> call({required String id, required bool approve}) {
    return approve
        ? repository.approveCollector(id)
        : repository.rejectCollector(id);
  }
}
