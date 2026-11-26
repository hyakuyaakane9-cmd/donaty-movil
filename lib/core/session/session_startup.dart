import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/profile_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/session/session_activity_service.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/pages/home_page.dart';
import 'package:donaty_movil/features/auth/presentation/pages/login_page.dart';

class SessionStartup extends StatefulWidget {
  const SessionStartup({super.key});

  @override
  State<SessionStartup> createState() => _SessionStartupState();
}

class _SessionStartupState extends State<SessionStartup> {
  User? _user;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final storage = sl<TokenStorage>();
      final role = await storage.readRole();
      final token = await storage.read();
      if (role == null || role.isEmpty || token == null || token.isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      final profile = await storage.readProfile(role: role);
      if (profile == null) {
        await storage.clear(role: role);
        if (mounted) setState(() => _loading = false);
        return;
      }

      final lastActivity = await storage.readLastActivity(role: role);
      if (lastActivity != null &&
          DateTime.now().difference(lastActivity) >=
              SessionActivityService.idleLimit) {
        await storage.clear(role: role);
        if (mounted) setState(() => _loading = false);
        return;
      }
      if (lastActivity == null) {
        await storage.saveLastActivity(DateTime.now(), role: role);
      }

      final user = User(
        id: (profile['id'] ?? '').toString(),
        name: (profile['name'] ?? '').toString(),
        email: (profile['email'] ?? '').toString(),
        role: AppRoles.normalize((profile['role'] ?? role).toString()),
        pendingApproval: profile['pendingApproval'] == true,
        active: profile['active'] != false,
      );
      if (user.id.isEmpty) {
        await storage.clear(role: role);
        if (mounted) setState(() => _loading = false);
        return;
      }

      try {
        await sl<DioClient>().dio.get(ProfileEndpoints.forRole(role).perfil);
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (status == 401 || status == 403) {
          await storage.clear(role: role);
          if (mounted) setState(() => _loading = false);
          return;
        }
        if (error.response != null && status != null && status < 500) {
          rethrow;
        }
      }

      await sl<DioClient>().refreshOfflineStatus();
      unawaited(sl<DioClient>().syncPendingOperations());
      if (mounted) setState(() => _user = user);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'No se pudo recuperar la sesión guardada.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _restore,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _error = null;
                    _loading = false;
                  }),
                  child: const Text('Ir al inicio de sesión'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final user = _user;
    if (user != null) return HomePage(user: user);
    return BlocProvider(
      create: (_) => sl<AuthBloc>(),
      child: const LoginPage(),
    );
  }
}
