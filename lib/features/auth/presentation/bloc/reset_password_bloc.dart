import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/auth/domain/usecases/reset_password_usecases.dart';

// ---------- Eventos ----------
abstract class ResetPasswordEvent extends Equatable {
  const ResetPasswordEvent();
  @override
  List<Object?> get props => [];
}

class ResetTokenCheckRequested extends ResetPasswordEvent {
  final String token;
  const ResetTokenCheckRequested(this.token);

  @override
  List<Object?> get props => [token];
}

class ResetPasswordSubmitted extends ResetPasswordEvent {
  final String token;
  final String password;
  final String confirmPassword;
  const ResetPasswordSubmitted({
    required this.token,
    required this.password,
    required this.confirmPassword,
  });

  @override
  List<Object?> get props => [token, password, confirmPassword];
}

// ---------- Estados ----------
abstract class ResetPasswordState extends Equatable {
  const ResetPasswordState();
  @override
  List<Object?> get props => [];
}

class ResetPasswordInitial extends ResetPasswordState {}

class ResetTokenChecking extends ResetPasswordState {}

class ResetTokenValid extends ResetPasswordState {}

class ResetTokenInvalid extends ResetPasswordState {
  final String message;
  const ResetTokenInvalid(this.message);

  @override
  List<Object?> get props => [message];
}

class ResetPasswordSubmitting extends ResetPasswordState {}

class ResetPasswordSuccess extends ResetPasswordState {}

class ResetPasswordFailure extends ResetPasswordState {
  final String message;
  const ResetPasswordFailure(this.message);

  @override
  List<Object?> get props => [message];
}

// ---------- Bloc ----------
class ResetPasswordBloc extends Bloc<ResetPasswordEvent, ResetPasswordState> {
  final ValidateResetTokenUseCase validateTokenUseCase;
  final ResetPasswordUseCase resetPasswordUseCase;

  ResetPasswordBloc({
    required this.validateTokenUseCase,
    required this.resetPasswordUseCase,
  }) : super(ResetPasswordInitial()) {
    on<ResetTokenCheckRequested>(_onCheck);
    on<ResetPasswordSubmitted>(_onSubmit);
  }

  Future<void> _onCheck(
    ResetTokenCheckRequested event,
    Emitter<ResetPasswordState> emit,
  ) async {
    emit(ResetTokenChecking());
    try {
      await validateTokenUseCase(event.token);
      emit(ResetTokenValid());
    } on Failure catch (f) {
      emit(ResetTokenInvalid(f.message));
    } catch (_) {
      emit(const ResetTokenInvalid('Ocurrió un error inesperado'));
    }
  }

  Future<void> _onSubmit(
    ResetPasswordSubmitted event,
    Emitter<ResetPasswordState> emit,
  ) async {
    emit(ResetPasswordSubmitting());
    try {
      await resetPasswordUseCase(
        token: event.token,
        password: event.password,
        confirmPassword: event.confirmPassword,
      );
      emit(ResetPasswordSuccess());
    } on Failure catch (f) {
      emit(ResetPasswordFailure(f.message));
    } catch (_) {
      emit(const ResetPasswordFailure('Ocurrió un error inesperado'));
    }
  }
}
