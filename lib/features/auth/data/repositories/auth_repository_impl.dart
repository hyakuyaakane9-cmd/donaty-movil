import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'package:donaty_movil/core/notifications/push_notification_service.dart';
import 'package:donaty_movil/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:donaty_movil/features/auth/data/models/user_model.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remote;
  final TokenStorage tokenStorage;
  final PushNotificationService pushNotifications;

  AuthRepositoryImpl(this.remote, this.tokenStorage, this.pushNotifications);

  @override
  Future<User> login(String email, String password, String role) async {
    final result = await remote.login(email, password, role);

    if (!result.user.active) {
      throw const Failure(
        'Esta cuenta ha sido desactivada y no puede iniciar sesión. '
        'Contacta al administrador de Donaty para solicitar la reactivación.',
      );
    }

    // Control de roles: el rol que devuelve el servidor debe ser el elegido.
    // Si no coincide, no se guarda el token y no se permite el ingreso.
    final actualRole = result.user.role;
    if (actualRole.isNotEmpty && !AppRoles.matches(actualRole, role)) {
      throw Failure(
        'Esta cuenta no tiene acceso como ${AppRoles.label(role)}. '
        'Elige el tipo de usuario correcto.',
      );
    }

    await tokenStorage.saveSession(
      token: result.token,
      refreshToken: result.refreshToken,
      role: actualRole.isEmpty ? role : actualRole,
      userId: result.user.id,
      userName: result.user.name,
      userEmail: result.user.email,
      pendingApproval: result.user.pendingApproval,
      active: result.user.active,
    );
    await pushNotifications.registerCurrentDevice();

    // Si no llega el rol, usamos el del acceso por el que entró.
    if (actualRole.isEmpty) {
      return UserModel(
        id: result.user.id,
        name: result.user.name,
        email: result.user.email,
        role: AppRoles.normalize(role),
      );
    }
    return result.user;
  }

  @override
  Future<User> loginWithGoogle(String idToken, String role) async {
    final result = await remote.googleLogin(idToken, role);
    if (!result.user.active) {
      throw const Failure(
        'Esta cuenta ha sido desactivada y no puede iniciar sesión. '
        'Contacta al administrador de Donaty para solicitar la reactivación.',
      );
    }
    final actualRole = result.user.role;
    if (actualRole.isNotEmpty && !AppRoles.matches(actualRole, role)) {
      throw Failure(
        'Esta cuenta de Google no tiene acceso como ${AppRoles.label(role)}. '
        'Elige el tipo de usuario correcto.',
      );
    }
    await tokenStorage.saveSession(
      token: result.token,
      refreshToken: result.refreshToken,
      role: actualRole.isEmpty ? role : actualRole,
      userId: result.user.id,
      userName: result.user.name,
      userEmail: result.user.email,
      pendingApproval: result.user.pendingApproval,
      active: result.user.active,
    );
    await pushNotifications.registerCurrentDevice();

    if (actualRole.isEmpty) {
      return UserModel(
        id: result.user.id,
        name: result.user.name,
        email: result.user.email,
        role: AppRoles.normalize(role),
      );
    }
    return result.user;
  }

  @override
  Future<void> restoreSession({
    required String token,
    required String role,
    String? refreshToken,
    User? user,
  }) async {
    await tokenStorage.saveSession(
      token: token,
      refreshToken: refreshToken,
      role: role,
      userId: user?.id,
      userName: user?.name,
      userEmail: user?.email,
      pendingApproval: user?.pendingApproval,
      active: user?.active,
    );
    await pushNotifications.registerCurrentDevice();
    try {
      await remote.validateSession(role);
    } on SessionExpiredFailure {
      await tokenStorage.clear();
      rethrow;
    }
  }

  @override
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
  }) {
    return remote.register(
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

  @override
  Future<void> forgotPassword(String email) {
    return remote.forgotPassword(email);
  }

  @override
  Future<String> resendConfirmation({
    required String email,
    required String role,
  }) {
    return remote.resendConfirmation(email: email, role: role);
  }

  @override
  Future<String> confirmEmail(String token, {String? role}) {
    return remote.confirmEmail(token, role: role);
  }

  @override
  Future<void> validateResetToken(String token) {
    return remote.validateResetToken(token);
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String password,
    required String confirmPassword,
  }) {
    return remote.resetPassword(
      token: token,
      password: password,
      confirmPassword: confirmPassword,
    );
  }
}
