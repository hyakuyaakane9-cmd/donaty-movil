import 'package:donaty_movil/features/auth/domain/repositories/auth_repository.dart';

class RegisterUseCase {
  final AuthRepository repository;

  RegisterUseCase(this.repository);

  Future<void> call({
    required String nombre,
    required String apellido,
    required String direccion,
    required String telefono,
    required String email,
    required String password,
    required String rol,
    String? ciudad,
    String? sector,
    String? fechaNacimiento,
    String? universidad,
    String? carrera,
    String? semestre,
    bool? perteneceAsociacion,
    String? asociacionEstudiantil,
    String? cargoAsociacion,
    bool aceptaTerminos = false,
    bool aceptaPrivacidad = false,
  }) {
    return repository.register(
      nombre: nombre,
      apellido: apellido,
      direccion: direccion,
      telefono: telefono,
      email: email,
      password: password,
      rol: rol,
      ciudad: ciudad,
      sector: sector,
      fechaNacimiento: fechaNacimiento,
      universidad: universidad,
      carrera: carrera,
      semestre: semestre,
      perteneceAsociacion: perteneceAsociacion,
      asociacionEstudiantil: asociacionEstudiantil,
      cargoAsociacion: cargoAsociacion,
      aceptaTerminos: aceptaTerminos,
      aceptaPrivacidad: aceptaPrivacidad,
    );
  }
}

class ResendConfirmationUseCase {
  final AuthRepository repository;

  ResendConfirmationUseCase(this.repository);

  Future<String> call({required String email, required String role}) {
    return repository.resendConfirmation(email: email, role: role);
  }
}
