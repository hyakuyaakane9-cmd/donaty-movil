import 'package:donaty_movil/features/profile/domain/entities/profile.dart';

class ProfileModel extends Profile {
  const ProfileModel({
    required super.id,
    required super.nombre,
    required super.apellido,
    required super.direccion,
    required super.telefono,
    required super.email,
    required super.rol,
    super.fotoUrl,
    super.ciudad,
    super.sector,
    super.fechaNacimiento,
    super.universidad,
    super.carrera,
    super.semestre,
    super.perteneceAsociacion,
    super.asociacionEstudiantil,
    super.cargoAsociacion,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: _str(json['_id'] ?? json['id']),
      nombre: _str(json['nombre'] ?? json['name']),
      apellido: _str(json['apellido']),
      direccion: _str(json['direccion']),
      telefono: _str(json['telefono']),
      email: _str(json['email'] ?? json['correo']),
      rol: _str(json['rol'] ?? json['role']),
      fotoUrl: _photo(json),
      ciudad: _str(json['ciudad']),
      sector: _str(json['sector']),
      fechaNacimiento: _str(json['fechaNacimiento']),
      universidad: _str(json['universidad']),
      carrera: _str(json['carrera']),
      semestre: _str(json['semestre']),
      perteneceAsociacion: _bool(json['perteneceAsociacion']),
      asociacionEstudiantil: _str(json['asociacionEstudiantil']),
      cargoAsociacion: _str(json['cargoAsociacion']),
    );
  }

  static String _str(dynamic v) => v == null ? '' : v.toString();

  static bool? _bool(dynamic value) {
    if (value is bool) return value;
    if (value is String) {
      switch (value.trim().toLowerCase()) {
        case 'true':
        case 'sí':
        case 'si':
          return true;
        case 'false':
        case 'no':
          return false;
      }
    }
    return null;
  }

  /// Busca la foto en los nombres de campo más comunes. Acepta una URL directa
  /// o un objeto tipo Cloudinary ({ secure_url / url }).
  static String _photo(Map<String, dynamic> json) {
    const keys = [
      'foto',
      'fotoPerfil',
      'fotoUrl',
      'imagen',
      'avatar',
      'avatarUrl',
      'photo',
      'profileImage',
    ];
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is Map) {
        final url = value['secure_url'] ?? value['url'];
        if (url is String && url.trim().isNotEmpty) return url.trim();
      }
    }
    return '';
  }
}
