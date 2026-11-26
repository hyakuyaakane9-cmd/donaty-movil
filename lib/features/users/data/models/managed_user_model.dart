import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';

class ManagedUserModel extends ManagedUser {
  const ManagedUserModel({
    required super.id,
    required super.nombre,
    required super.apellido,
    required super.email,
    required super.telefono,
    required super.direccion,
    required super.rol,
    required super.activo,
    super.aprobado,
    super.confirmEmail,
    super.createdAt,
  });

  factory ManagedUserModel.fromJson(Map<String, dynamic> json) {
    final aprobado = json['aprobado'];
    return ManagedUserModel(
      id: _str(json['_id'] ?? json['id']),
      nombre: _str(json['nombre']),
      apellido: _str(json['apellido']),
      email: _str(json['email'] ?? json['correo']),
      telefono: _str(json['telefono']),
      direccion: _str(json['direccion']),
      rol: _str(json['rol'] ?? json['role']),
      activo: json['status'] != false,
      aprobado: aprobado is bool ? aprobado : null,
      confirmEmail: json['confirmEmail'] == true,
      createdAt: _date(json['createdAt']),
    );
  }

  static String _str(dynamic v) => v == null ? '' : v.toString().trim();

  static DateTime? _date(dynamic v) {
    if (v is! String || v.trim().isEmpty) return null;
    return DateTime.tryParse(v.trim())?.toLocal();
  }
}
