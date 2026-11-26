import 'package:equatable/equatable.dart';

class Profile extends Equatable {
  final String id;
  final String nombre;
  final String apellido;
  final String direccion;
  final String telefono;
  final String email;
  final String rol;
  final String fotoUrl;
  final String ciudad;
  final String sector;
  final String fechaNacimiento;
  final String universidad;
  final String carrera;
  final String semestre;
  final bool? perteneceAsociacion;
  final String asociacionEstudiantil;
  final String cargoAsociacion;

  const Profile({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.direccion,
    required this.telefono,
    required this.email,
    required this.rol,
    this.fotoUrl = '',
    this.ciudad = '',
    this.sector = '',
    this.fechaNacimiento = '',
    this.universidad = '',
    this.carrera = '',
    this.semestre = '',
    this.perteneceAsociacion,
    this.asociacionEstudiantil = '',
    this.cargoAsociacion = '',
  });

  String get fullName => '$nombre $apellido'.trim();

  String get initials {
    final a = nombre.trim().isNotEmpty ? nombre.trim()[0] : '';
    final b = apellido.trim().isNotEmpty ? apellido.trim()[0] : '';
    final result = '$a$b'.toUpperCase();
    return result.isEmpty ? '?' : result;
  }

  String get roleLabel {
    final r = rol.toLowerCase();
    if (r.contains('admin')) return 'Administrador';
    if (r.contains('recolector')) return 'Recolector';
    if (r.contains('donante')) return 'Donante';
    return rol.isEmpty ? '—' : rol[0].toUpperCase() + rol.substring(1);
  }

  Profile copyWith({String? id, String? rol, String? fotoUrl}) {
    return Profile(
      id: id ?? this.id,
      nombre: nombre,
      apellido: apellido,
      direccion: direccion,
      telefono: telefono,
      email: email,
      rol: rol ?? this.rol,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      ciudad: ciudad,
      sector: sector,
      fechaNacimiento: fechaNacimiento,
      universidad: universidad,
      carrera: carrera,
      semestre: semestre,
      perteneceAsociacion: perteneceAsociacion,
      asociacionEstudiantil: asociacionEstudiantil,
      cargoAsociacion: cargoAsociacion,
    );
  }

  @override
  List<Object?> get props => [
    id,
    nombre,
    apellido,
    direccion,
    telefono,
    email,
    rol,
    fotoUrl,
    ciudad,
    sector,
    fechaNacimiento,
    universidad,
    carrera,
    semestre,
    perteneceAsociacion,
    asociacionEstudiantil,
    cargoAsociacion,
  ];
}
