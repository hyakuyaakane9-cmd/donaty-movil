import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';

class BiometricSession {
  final String token;
  final String? refreshToken;
  final User user;

  const BiometricSession({
    required this.token,
    required this.user,
    this.refreshToken,
  });
}

/// Guarda una sesión cifrada (Android Keystore) que se desbloquea con
/// huella o Face ID. No se guarda la contraseña.
class BiometricService {
  static const MethodChannel _settingsChannel = MethodChannel(
    'donaty/biometric_settings',
  );

  Future<bool> openEnrollmentSettings() async {
    try {
      return await _settingsChannel.invokeMethod<bool>(
            'openEnrollmentSettings',
          ) ??
          false;
    } on PlatformException catch (e) {
      debugPrint('No se pudo abrir la configuración biométrica: ${e.message}');
      return false;
    }
  }

  static const _sessionKey = 'bio_sessions';
  static const _legacySessionKey = 'bio_session';
  static const _pendingKey = 'bio_pending_email';
  static const _offeredKey = 'bio_offered_email';
  static const _pendingApprovalKey = 'bio_pending_approval';

  String _pendingEmailKeyFor(String email, {String? role}) =>
      role == null
          ? '${_pendingKey}_${email.trim().toLowerCase()}'
          : '${_pendingKey}_${AppRoles.normalize(role)}_${email.trim().toLowerCase()}';

  String _pendingApprovalKeyFor(String email, {String? role}) =>
      role == null
          ? '${_pendingApprovalKey}_${email.trim().toLowerCase()}'
          : '${_pendingApprovalKey}_${AppRoles.normalize(role)}_${email.trim().toLowerCase()}';

  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;
  final TokenStorage _tokenStorage;

  BiometricService(this._auth, this._storage, this._tokenStorage);

  /// Traduce el error técnico a un mensaje que diga qué falta configurar.
  String _messageFor(PlatformException e) {
    final code = e.code.toLowerCase();
    final text = (e.message ?? '').toLowerCase();
    debugPrint('Biometría: code=${e.code} message=${e.message}');

    if (text.contains('permission')) {
      return 'Falta el permiso USE_BIOMETRIC en AndroidManifest.xml. '
          'Agrégalo, desinstala la app y vuelve a instalarla.';
    }
    if (text.contains('appcompat')) {
      return 'Falta usar un tema AppCompat en styles.xml '
          '(Theme.AppCompat.DayNight.NoActionBar).';
    }
    if (code == 'no_fragment_activity') {
      return 'MainActivity debe extender FlutterFragmentActivity. '
          'Corrígelo y vuelve a compilar la app.';
    }
    if (code == 'notenrolled') {
      return 'No hay una huella o rostro registrado en tu celular. '
          'Regístralo en Ajustes > Seguridad y vuelve a intentar.';
    }
    if (code == 'passcodenotset') {
      return 'Configura un bloqueo de pantalla (PIN, patrón o contraseña) '
          'para poder usar la biometría.';
    }
    if (code == 'lockedout') {
      return 'Demasiados intentos fallidos. Espera unos segundos e inténtalo de nuevo.';
    }
    if (code == 'permanentlylockedout') {
      return 'La biometría quedó bloqueada. Desbloquea tu celular con tu PIN '
          'para volver a usarla.';
    }
    if (code == 'notavailable') {
      return 'La biometría no está disponible en este dispositivo.';
    }
    return 'No se pudo usar la biometría (${e.code}).';
  }

  /// null si se puede usar; si no, el motivo en texto.
  Future<String?> unavailableReason() async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) {
        return 'Este celular no es compatible con huella o rostro, o no tiene '
            'un bloqueo de pantalla configurado.';
      }
      final canCheck = await _auth.canCheckBiometrics;
      final types = await _auth.getAvailableBiometrics();
      if (!canCheck || types.isEmpty) {
        return 'No hay una huella o rostro registrado en tu celular. '
            'Regístralo en Ajustes > Seguridad y vuelve a intentar.';
      }
      return null;
    } on PlatformException catch (e) {
      return _messageFor(e);
    }
  }

  Future<bool> isAvailable() async => (await unavailableReason()) == null;

  /// true si confirmó, false si canceló. Lanza [Failure] si hay un problema.
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } on PlatformException catch (e) {
      throw Failure(_messageFor(e));
    }
  }

  // ---------- Sesión guardada ----------

  Future<bool> hasSession({String? role}) async =>
      (await sessionEmail(role: role)) != null;

  Future<String?> sessionEmail({String? role}) async {
    final session = await readSession(role: role);
    return session?.user.email.toLowerCase();
  }

  String _sessionId(String role, String email) =>
      '${AppRoles.normalize(role)}|${email.trim().toLowerCase()}';

  Future<Map<String, dynamic>> _readSessions() async {
    final raw = await _storage.read(key: _sessionKey);
    if (raw == null || raw.isEmpty) {
      final legacyRaw = await _storage.read(key: _legacySessionKey);
      if (legacyRaw == null || legacyRaw.isEmpty) return {};
      try {
        final legacySession = jsonDecode(legacyRaw) as Map<String, dynamic>;
        final role = AppRoles.normalize(
          (legacySession['role'] ?? AppRoles.donante).toString(),
        );
        final email = (legacySession['email'] ?? '').toString();
        final migrated = {_sessionId(role, email): legacySession};
        await _storage.write(key: _sessionKey, value: jsonEncode(migrated));
        await _storage.delete(key: _legacySessionKey);
        return migrated;
      } catch (_) {
        await _storage.delete(key: _legacySessionKey);
        return {};
      }
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded.containsKey('token')) {
        final legacyRole = AppRoles.normalize(
          (decoded['role'] ?? AppRoles.donante).toString(),
        );
        final email = (decoded['email'] ?? '').toString();
        final migrated = {_sessionId(legacyRole, email): decoded};
        await _storage.write(key: _sessionKey, value: jsonEncode(migrated));
        return migrated;
      }
      final normalized = <String, dynamic>{};
      for (final entry in decoded.entries) {
        if (entry.value is! Map) continue;
        final data = Map<String, dynamic>.from(entry.value as Map);
        final role = AppRoles.normalize(
          (data['role'] ?? entry.key.split('|').first).toString(),
        );
        final email = (data['email'] ?? '').toString();
        normalized[_sessionId(role, email)] = data;
      }
      if (normalized.keys.toSet().difference(decoded.keys.toSet()).isNotEmpty) {
        await _storage.write(key: _sessionKey, value: jsonEncode(normalized));
      }
      return normalized;
    } catch (_) {
      await _storage.delete(key: _sessionKey);
      return {};
    }
  }

  Future<BiometricSession?> readSession({String? role}) async {
    final available = await readSessionsForRole(role);
    return available.firstOrNull;
  }

  Future<List<BiometricSession>> readSessionsForRole(String? role) async {
    final sessions = await _readSessions();
    final expectedRole = role == null ? null : AppRoles.normalize(role);
    return sessions.entries
        .where(
          (entry) =>
              expectedRole == null || entry.key.startsWith('$expectedRole|'),
        )
        .map((entry) => _sessionFromMap(entry.value))
        .whereType<BiometricSession>()
        .toList();
  }

  BiometricSession? _sessionFromMap(dynamic sessionData) {
    if (sessionData is! Map) return null;
    final map = Map<String, dynamic>.from(sessionData);
    final token = (map['token'] ?? '').toString();
    if (token.isEmpty) return null;
    return BiometricSession(
      token: token,
      refreshToken: (map['refreshToken'] ?? '').toString().trim().isEmpty
          ? null
          : (map['refreshToken'] ?? '').toString(),
      user: User(
        id: (map['id'] ?? '').toString(),
        name: (map['name'] ?? '').toString(),
        email: (map['email'] ?? '').toString(),
        role: (map['role'] ?? '').toString(),
        pendingApproval: map['pendingApproval'] == true,
      ),
    );
  }

  Future<void> clearSession({String? role, String? email}) async {
    if (role == null) {
      await _storage.delete(key: _sessionKey);
      await _storage.delete(key: _legacySessionKey);
      return;
    }
    final sessions = await _readSessions();
    if (email != null) {
      sessions.remove(_sessionId(role, email));
    } else {
      sessions.removeWhere(
        (key, _) => key.startsWith('${AppRoles.normalize(role)}|'),
      );
    }
    if (sessions.isEmpty) {
      await _storage.delete(key: _sessionKey);
    } else {
      await _storage.write(key: _sessionKey, value: jsonEncode(sessions));
    }
  }

  /// Replaces an enrolled account's access token after a fresh password/Google
  /// login, without asking the user to enroll biometrics again.
  Future<bool> refreshEnrolledSession(User user) async {
    final sessions = await _readSessions();
    final role = AppRoles.normalize(user.role);
    final sessionId = _sessionId(role, user.email);
    final existing = sessions[sessionId];
    if (existing is! Map) return false;

    final token = await _tokenStorage.read();
    if (token == null || token.isEmpty) return false;
    final refreshToken = await _tokenStorage.readRefreshToken();

    final updated = Map<String, dynamic>.from(existing);
    updated.addAll({
      'token': token,
      if (refreshToken != null) 'refreshToken': refreshToken,
      'id': user.id,
      'name': user.name,
      'email': user.email,
      'role': user.role,
      'pendingApproval': user.pendingApproval,
    });
    sessions[sessionId] = updated;
    await _storage.write(key: _sessionKey, value: jsonEncode(sessions));
    return true;
  }

  /// Pide la huella y guarda la sesión actual (el token ya guardado al iniciar sesión).
  Future<bool> enroll(User user) async {
    try {
      if (!await isAvailable()) return false;
      final ok = await authenticate(
        'Confirma tu identidad para activar el ingreso con biometría',
      );
      if (!ok) return false;

      final token = await _tokenStorage.read();
      if (token == null || token.isEmpty) return false;
      final refreshToken = await _tokenStorage.readRefreshToken();

      final sessions = await _readSessions();
      final role = AppRoles.normalize(user.role);
      sessions[_sessionId(role, user.email)] = {
        'token': token,
        if (refreshToken != null) 'refreshToken': refreshToken,
        'id': user.id,
        'name': user.name,
        'email': user.email,
        'role': user.role,
        'pendingApproval': user.pendingApproval,
      };
      await _storage.write(key: _sessionKey, value: jsonEncode(sessions));

      final savedSessions = await readSessionsForRole(role);
      return savedSessions.any(
        (session) =>
            session.user.email.trim().toLowerCase() ==
                user.email.trim().toLowerCase() &&
            session.token == token,
      );
    } catch (e) {
      debugPrint('No se pudo activar la biometría: $e');
      return false;
    }
  }

  // ---------- Activación pendiente desde el registro ----------

  Future<void> setPendingEnrollment(String email, {String? role}) => _storage.write(
    key: _pendingEmailKeyFor(email, role: role),
    value: email.trim().toLowerCase(),
  );

  /// True si este correo había pedido activar la biometría en el registro.
  /// Siempre limpia la marca para no volver a preguntar.
  Future<bool> consumePendingFor(String email, {String? role}) async {
    final key = _pendingEmailKeyFor(email, role: role);
    final pending = await _storage.read(key: key);
    if (pending == null) return false;
    await _storage.delete(key: key);
    return pending == email.trim().toLowerCase();
  }

  // ---------- Aviso "¿Activar biometría?" ----------

  String _offeredKeyFor(String email, String? role) => role == null
      ? _offeredKey
      : '${_offeredKey}_${AppRoles.normalize(role)}_${email.trim().toLowerCase()}';

  Future<bool> wasOfferedTo(String email, {String? role}) async {
    final offered = await _storage.read(key: _offeredKeyFor(email, role));
    return offered == email.trim().toLowerCase();
  }

  Future<void> markOffered(String email, {String? role}) => _storage.write(
    key: _offeredKeyFor(email, role),
    value: email.trim().toLowerCase(),
  );

  Future<void> markPendingApproval(String email, {String? role}) => _storage.write(
    key: _pendingApprovalKeyFor(email, role: role),
    value: email.trim().toLowerCase(),
  );

  Future<bool> isPendingApproval(String email, {String? role}) async {
    final value = await _storage.read(
      key: _pendingApprovalKeyFor(email, role: role),
    );
    return value == email.trim().toLowerCase();
  }
}
