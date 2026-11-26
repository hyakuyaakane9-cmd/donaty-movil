import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/auth/domain/usecases/biometric_login_usecase.dart';
import 'package:donaty_movil/features/auth/domain/usecases/google_login_usecase.dart';
import 'package:donaty_movil/features/auth/domain/usecases/login_usecase.dart';

// ---------- Eventos ----------
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class LoginSubmitted extends AuthEvent {
  final String email;
  final String password;

  /// Tipo de usuario elegido: donante, recolector o admin.
  final String role;

  const LoginSubmitted(this.email, this.password, this.role);

  @override
  List<Object?> get props => [email, password, role];
}

class GoogleLoginRequested extends AuthEvent {
  final String role;

  const GoogleLoginRequested(this.role);

  @override
  List<Object?> get props => [role];
}

class BiometricLoginRequested extends AuthEvent {
  final String role;
  final String? email;

  const BiometricLoginRequested(this.role, {this.email});

  @override
  List<Object?> get props => [role, email];
}

// ---------- Estados ----------
abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthGoogleLoading extends AuthLoading {
  const AuthGoogleLoading();
}

class AuthSuccess extends AuthState {
  final User user;
  final bool viaBiometric;
  const AuthSuccess(this.user, {this.viaBiometric = false});

  @override
  List<Object?> get props => [user, viaBiometric];
}

class AuthFailure extends AuthState {
  final String message;
  const AuthFailure(this.message);

  @override
  List<Object?> get props => [message];
}

// ---------- Bloc ----------
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase loginUseCase;
  final GoogleLoginUseCase googleLoginUseCase;
  final BiometricLoginUseCase biometricLoginUseCase;

  AuthBloc({
    required this.loginUseCase,
    required this.googleLoginUseCase,
    required this.biometricLoginUseCase,
  }) : super(AuthInitial()) {
    on<LoginSubmitted>(_onLoginSubmitted);
    on<GoogleLoginRequested>(_onGoogleLogin);
    on<BiometricLoginRequested>(_onBiometricLogin);
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await loginUseCase(event.email, event.password, event.role);
      emit(AuthSuccess(user));
    } on Failure catch (f) {
      emit(AuthFailure(f.message));
    } catch (_) {
      emit(const AuthFailure('Ocurrió un error inesperado'));
    }
  }

  Future<void> _onGoogleLogin(
    GoogleLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthGoogleLoading());
    try {
      final user = await googleLoginUseCase(event.role);
      if (user == null) {
        emit(AuthInitial()); // La persona canceló: sin mensaje de error.
        return;
      }
      emit(AuthSuccess(user));
    } on Failure catch (f) {
      emit(AuthFailure(f.message));
    } catch (_) {
      emit(const AuthFailure('Ocurrió un error inesperado'));
    }
  }

  Future<void> _onBiometricLogin(
    BiometricLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await biometricLoginUseCase(event.role, email: event.email);
      if (user == null) {
        emit(AuthInitial()); // Canceló la huella.
        return;
      }
      emit(AuthSuccess(user, viaBiometric: true));
    } on Failure catch (f) {
      emit(AuthFailure(f.message));
    } catch (_) {
      emit(const AuthFailure('Ocurrió un error inesperado'));
    }
  }
}
