import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _legacyTokenKey = 'auth_token';
  static const _legacyRefreshKey = 'auth_refresh_token';
  static const _legacyRoleKey = 'auth_role';
  static const _activeRoleKey = 'auth_active_role';
  static const _sessionPrefix = 'auth_session_';

  final FlutterSecureStorage _storage;

  TokenStorage(this._storage);

  String _key(String role, String field) =>
      '$_sessionPrefix${role.trim().toLowerCase()}_$field';

  Future<String?> _activeRole() async =>
      await _storage.read(key: _activeRoleKey) ??
      await _storage.read(key: _legacyRoleKey);

  Future<void> save(String token) async {
    final role = await _activeRole();
    if (role == null || role.isEmpty) {
      await _storage.write(key: _legacyTokenKey, value: token);
      return;
    }
    await _storage.write(key: _key(role, 'token'), value: token);
  }

  Future<void> saveSession({
    required String token,
    required String role,
    String? refreshToken,
    String? userId,
    String? userName,
    String? userEmail,
    bool? pendingApproval,
    bool? active,
  }) async {
    final normalizedRole = role.trim().toLowerCase();
    final encodedKey = _key(normalizedRole, 'token');
    await _storage.write(key: encodedKey, value: token);
    await _storage.write(
      key: _key(normalizedRole, 'role'),
      value: normalizedRole,
    );
    await _storage.write(key: _activeRoleKey, value: normalizedRole);

    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(
        key: _key(normalizedRole, 'refresh_token'),
        value: refreshToken,
      );
    } else {
      await _storage.delete(key: _key(normalizedRole, 'refresh_token'));
    }

    if (userId != null || userName != null || userEmail != null) {
      final profile = <String, dynamic>{
        'id': userId ?? '',
        'name': userName ?? '',
        'email': userEmail ?? '',
        'role': normalizedRole,
        if (pendingApproval != null) 'pendingApproval': pendingApproval,
        if (active != null) 'active': active,
      };
      await _storage.write(
        key: _key(normalizedRole, 'profile'),
        value: jsonEncode(profile),
      );
      await saveLastActivity(DateTime.now(), role: normalizedRole);
    }

    // Keep the legacy keys readable for background workers still using them.
    await _storage.write(key: _legacyTokenKey, value: token);
    await _storage.write(key: _legacyRoleKey, value: normalizedRole);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _legacyRefreshKey, value: refreshToken);
    } else {
      await _storage.delete(key: _legacyRefreshKey);
    }
  }

  Future<String?> read() async {
    final role = await _activeRole();
    if (role == null || role.isEmpty) {
      return _storage.read(key: _legacyTokenKey);
    }
    return await _storage.read(key: _key(role, 'token')) ??
        await _storage.read(key: _legacyTokenKey);
  }

  Future<String?> readRefreshToken() async {
    final role = await _activeRole();
    if (role == null || role.isEmpty) {
      return _storage.read(key: _legacyRefreshKey);
    }
    return await _storage.read(key: _key(role, 'refresh_token')) ??
        await _storage.read(key: _legacyRefreshKey);
  }

  Future<String?> readRole() => _activeRole();

  Future<Map<String, dynamic>?> readProfile({String? role}) async {
    final sessionRole = role ?? await _activeRole();
    if (sessionRole == null || sessionRole.isEmpty) return null;
    final raw = await _storage.read(key: _key(sessionRole, 'profile'));
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return Map<String, dynamic>.from(decoded);
  }

  Future<DateTime?> readLastActivity({String? role}) async {
    final sessionRole = role ?? await _activeRole();
    if (sessionRole == null || sessionRole.isEmpty) return null;
    final raw = await _storage.read(key: _key(sessionRole, 'last_activity'));
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> saveLastActivity(DateTime value, {String? role}) async {
    final sessionRole = role ?? await _activeRole();
    if (sessionRole == null || sessionRole.isEmpty) return;
    await _storage.write(
      key: _key(sessionRole, 'last_activity'),
      value: value.toUtc().toIso8601String(),
    );
  }

  Future<void> clear({String? role}) async {
    final sessionRole = role ?? await _activeRole();
    if (sessionRole != null && sessionRole.isNotEmpty) {
      for (final field in [
        'token',
        'refresh_token',
        'role',
        'profile',
        'last_activity',
      ]) {
        await _storage.delete(key: _key(sessionRole, field));
      }
    }
    if (role == null || role == await _activeRole()) {
      await _storage.delete(key: _activeRoleKey);
      await _storage.delete(key: _legacyTokenKey);
      await _storage.delete(key: _legacyRefreshKey);
      await _storage.delete(key: _legacyRoleKey);
    }
  }
}
