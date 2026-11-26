// PANTALLA: Confirmación de correo electrónico.
// FUNCIÓN: Procesar y mostrar el resultado de la verificación de cuenta.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/navigation/app_navigator.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/confirm_email_bloc.dart';

const String _collectorPendingMessage =
    'Tu correo fue confirmado. Tu cuenta de recolector está pendiente de '
    'aprobación del administrador. Podrás iniciar sesión cuando sea aprobada.';

const String _defaultSuccessMessage =
    'Correo confirmado correctamente. Ya puedes iniciar sesión';

bool _isCollector(String role) =>
    AppRoles.normalize(role) == AppRoles.recolector;

class ConfirmEmailPage extends StatelessWidget {
  final String token;
  final String? role;

  const ConfirmEmailPage({super.key, required this.token, this.role});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<ConfirmEmailBloc>()..add(ConfirmEmailRequested(token, role: role)),
      child: const _ConfirmEmailView(),
    );
  }
}

class _ConfirmEmailView extends StatelessWidget {
  const _ConfirmEmailView();

  Future<void> _onSuccess(BuildContext context, String role) async {
    if (_isCollector(role)) {
      await AppDialog.show(
        context,
        title: '¡Correo confirmado!',
        message: _collectorPendingMessage,
        type: AppDialogType.info,
        dismissible: false,
      );
    } else {
      await AppDialog.success(
        context,
        _defaultSuccessMessage,
        title: '¡Correo confirmado!',
      );
    }
    // Siempre termina en el login, sin iniciar sesión automáticamente.
    goToLogin();
  }

  Future<void> _onFailure(BuildContext context, String message) async {
    await AppDialog.error(
      context,
      message,
      title: 'No se pudo confirmar el correo',
    );
    goToLogin();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: BlocConsumer<ConfirmEmailBloc, ConfirmEmailState>(
            listener: (context, state) {
              if (state is ConfirmEmailSuccess) {
                _onSuccess(context, state.role);
              } else if (state is ConfirmEmailFailure) {
                _onFailure(context, state.message);
              }
            },
            builder: (context, state) {
              final scheme = Theme.of(context).colorScheme;

              if (state is ConfirmEmailSuccess) {
                final pending = _isCollector(state.role);
                return _ResultView(
                  icon: pending
                      ? Icons.hourglass_top_outlined
                      : Icons.check_circle_outline,
                  color: pending ? Colors.orange : Colors.green,
                  text: pending
                      ? _collectorPendingMessage
                      : _defaultSuccessMessage,
                );
              }
              if (state is ConfirmEmailFailure) {
                return _ResultView(
                  icon: Icons.error_outline,
                  color: scheme.error,
                  text: state.message,
                );
              }
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Confirmando tu correo...'),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _ResultView({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: color),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: goToLogin,
              child: const Text('Ir a iniciar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
