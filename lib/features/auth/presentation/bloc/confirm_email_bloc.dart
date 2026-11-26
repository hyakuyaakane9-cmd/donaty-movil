import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/auth/domain/usecases/confirm_email_usecase.dart';

// ---------- Eventos ----------
abstract class ConfirmEmailEvent extends Equatable {
  const ConfirmEmailEvent();
  @override
  List<Object?> get props => [];
}

class ConfirmEmailRequested extends ConfirmEmailEvent {
  final String token;
  final String? role;
  const ConfirmEmailRequested(this.token, {this.role});

  @override
  List<Object?> get props => [token, role];
}

// ---------- Estados ----------
abstract class ConfirmEmailState extends Equatable {
  const ConfirmEmailState();
  @override
  List<Object?> get props => [];
}

class ConfirmEmailInitial extends ConfirmEmailState {}

class ConfirmEmailLoading extends ConfirmEmailState {}

class ConfirmEmailSuccess extends ConfirmEmailState {
  /// Rol de la cuenta confirmada (donante, recolector, admin o vacío).
  final String role;
  const ConfirmEmailSuccess(this.role);

  @override
  List<Object?> get props => [role];
}

class ConfirmEmailFailure extends ConfirmEmailState {
  final String message;
  const ConfirmEmailFailure(this.message);

  @override
  List<Object?> get props => [message];
}

// ---------- Bloc ----------
class ConfirmEmailBloc extends Bloc<ConfirmEmailEvent, ConfirmEmailState> {
  final ConfirmEmailUseCase confirmEmailUseCase;

  ConfirmEmailBloc(this.confirmEmailUseCase) : super(ConfirmEmailInitial()) {
    on<ConfirmEmailRequested>(_onRequested);
  }

  Future<void> _onRequested(
    ConfirmEmailRequested event,
    Emitter<ConfirmEmailState> emit,
  ) async {
    emit(ConfirmEmailLoading());
    try {
      final confirmedRole = await confirmEmailUseCase(
        event.token,
        role: event.role,
      );
      emit(ConfirmEmailSuccess(confirmedRole));
    } on Failure catch (f) {
      emit(ConfirmEmailFailure(f.message));
    } catch (_) {
      emit(const ConfirmEmailFailure('Ocurrió un error inesperado'));
    }
  }
}
