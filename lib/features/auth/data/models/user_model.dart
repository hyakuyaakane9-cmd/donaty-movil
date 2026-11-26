import 'package:donaty_movil/features/auth/domain/entities/user.dart';

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
    super.role,
    super.pendingApproval,
    super.active,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? json['nombre'] ?? '').toString(),
      email: (json['email'] ?? json['correo'] ?? '').toString(),
      role: (json['role'] ?? json['rol'] ?? '').toString(),
      pendingApproval: _pendingApproval(json),
      active: _isActive(json),
    );
  }

  static bool _pendingApproval(Map<String, dynamic> json) {
    final value =
        json['pendingApproval'] ??
        json['pendienteAprobacion'] ??
        json['requiereAprobacion'] ??
        json['aprobado'];
    if (value is bool) return value;
    final status = (json['estado'] ?? json['status'] ?? '')
        .toString()
        .toLowerCase();
    return status.contains('pendiente') || status.contains('espera');
  }

  static bool _isActive(Map<String, dynamic> json) {
    final value = json['active'] ?? json['activo'] ?? json['isActive'];
    if (value is bool) return value;
    final status = (json['status'] ?? json['estado'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (status.contains('desactiv') ||
        status.contains('inactiv') ||
        status == 'disabled' ||
        status == 'inactive') {
      return false;
    }
    return true;
  }
}
