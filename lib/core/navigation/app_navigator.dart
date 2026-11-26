import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/pages/login_page.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Route<void> loginRoute({String? message}) {
  return MaterialPageRoute<void>(
    builder: (_) => BlocProvider(
      create: (_) => sl<AuthBloc>(),
      child: LoginPage(initialMessage: message),
    ),
  );
}

/// Lleva al login y limpia el historial de pantallas (no inicia sesión).
void goToLogin({String? message}) {
  appNavigatorKey.currentState?.pushAndRemoveUntil(
    loginRoute(message: message),
    (route) => false,
  );
}
