import 'package:donaty_movil/features/auth/domain/entities/user.dart';

abstract class AuthRepository {
  /// [role] es el tipo de usuario elegido: donante, recolector o admin.
  Future<User> login(String email, String password, String role);

  Future<User> loginWithGoogle(String idToken, String role);

  /// Reactiva una sesión guardada (ingreso con biometría) validando el token.
  Future<void> restoreSession({
    required String token,
    required String role,
    String? refreshToken,
    User? user,
  });

  Future<void> register({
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
  });

  Future<void> forgotPassword(String email);

  Future<String> resendConfirmation({
    required String email,
    required String role,
  });

  /// Devuelve el rol de la cuenta confirmada (puede venir vacío).
  Future<String> confirmEmail(String token, {String? role});

  Future<void> validateResetToken(String token);

  Future<void> resetPassword({
    required String token,
    required String password,
    required String confirmPassword,
  });
}
