// PANTALLA: Menú de ajustes.
// FUNCIÓN: Navegar a perfil, seguridad y opciones de sesión.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/location/collector_location_tracking_service.dart';
import 'package:donaty_movil/core/navigation/app_navigator.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/notifications/push_notification_service.dart';
import 'package:donaty_movil/core/session/session_activity_service.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/profile/presentation/bloc/change_password_bloc.dart';
import 'package:donaty_movil/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:donaty_movil/features/profile/presentation/pages/change_password_page.dart';
import 'package:donaty_movil/features/profile/presentation/pages/settings_page.dart';

class SettingsMenuPage extends StatelessWidget {
  final User user;

  const SettingsMenuPage({super.key, required this.user});

  void _openProfile(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) =>
              sl<ProfileBloc>()..add(ProfileLoadRequested(role: user.role)),
          child: SettingsPage(user: user),
        ),
      ),
    );
  }

  void _openSecurity(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => sl<ChangePasswordBloc>(),
          child: ChangePasswordPage(role: user.role, id: user.id),
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Quieres salir de tu cuenta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (AppRoles.normalize(user.role) == AppRoles.recolector) {
      await sl<CollectorLocationTrackingService>().stop();
    }
    await sl<PushNotificationService>().deactivateCurrentDevice();
    await sl<TokenStorage>().clear();
    sl<SessionActivityService>().sessionEnded();
    await sl<DioClient>().refreshOfflineStatus();
    goToLogin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          _SettingsOption(
            icon: Icons.person_outline,
            title: 'Perfil',
            subtitle: 'Consulta y edita tus datos personales',
            onTap: () => _openProfile(context),
          ),
          _SettingsOption(
            icon: Icons.shield_outlined,
            title: 'Cambiar contraseña',
            subtitle: 'Actualiza tu contraseña de acceso',
            onTap: () => _openSecurity(context),
          ),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB42318),
              side: const BorderSide(color: Color(0xFFF04438)),
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
