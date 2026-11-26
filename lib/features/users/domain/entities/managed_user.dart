import 'package:equatable/equatable.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';

enum UserAccountStatus { active, inactive, pending }

class ManagedUser extends Equatable {
  final String id;
  final String nombre;
  final String apellido;
  final String email;
  final String telefono;
  final String direccion;
  final String rol;
  final bool activo;

  /// Solo aplica a recolectores. null = sin dato (cuentas anteriores a la aprobación).
  final bool? aprobado;
  final bool confirmEmail;
  final DateTime? createdAt;

  const ManagedUser({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.email,
    required this.telefono,
    required this.direccion,
    required this.rol,
    required this.activo,
    this.aprobado,
    this.confirmEmail = false,
    this.createdAt,
  });

  String get fullName => '$nombre $apellido'.trim();

  String get initials {
    final a = nombre.trim().isNotEmpty ? nombre.trim()[0] : '';
    final b = apellido.trim().isNotEmpty ? apellido.trim()[0] : '';
    final result = '$a$b'.toUpperCase();
    return result.isEmpty ? '?' : result;
  }

  String get role => AppRoles.normalize(rol);
  String get roleLabel => AppRoles.label(rol);

  bool get isCollector => role == AppRoles.recolector;

  /// Recolector con la cuenta activa que espera la aprobación del administrador.
  bool get isPendingCollector => isCollector && activo && aprobado == false;

  UserAccountStatus get status {
    if (!activo) return UserAccountStatus.inactive;
    if (isPendingCollector) return UserAccountStatus.pending;
    return UserAccountStatus.active;
  }

  @override
  List<Object?> get props => [
    id,
    nombre,
    apellido,
    email,
    telefono,
    direccion,
    rol,
    activo,
    aprobado,
    confirmEmail,
    createdAt,
  ];
}

class UserActionResult {
  final ManagedUser user;
  final String message;

  const UserActionResult({required this.user, required this.message});
}
