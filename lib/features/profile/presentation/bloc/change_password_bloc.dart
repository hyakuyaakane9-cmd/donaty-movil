import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/profile/domain/usecases/profile_usecases.dart';

// ---------- Eventos ----------
abstract class ChangePasswordEvent extends Equatable {
  const ChangePasswordEvent();
  @override
  List<Object?> get props => [];
}

class ChangePasswordSubmitted extends ChangePasswordEvent {
  final String role;
  final String id;
  final String currentPassword;
  final String newPassword;
  const ChangePasswordSubmitted({
    required this.role,
    required this.id,
    required this.currentPassword,
    required this.newPassword,
  });

  @override
  List<Object?> get props => [role, id, currentPassword, newPassword];
}

// ---------- Estados ----------
abstract class ChangePasswordState extends Equatable {
  const ChangePasswordState();
  @override
  List<Object?> get props => [];
}

class ChangePasswordInitial extends ChangePasswordState {}

class ChangePasswordLoading extends ChangePasswordState {}

class ChangePasswordSuccess extends ChangePasswordState {}

class ChangePasswordFailure extends ChangePasswordState {
  final String message;
  const ChangePasswordFailure(this.message);

  @override
  List<Object?> get props => [message];
}

// ---------- Bloc ----------
class ChangePasswordBloc
    extends Bloc<ChangePasswordEvent, ChangePasswordState> {
  final ChangePasswordUseCase changePasswordUseCase;

  ChangePasswordBloc(this.changePasswordUseCase)
    : super(ChangePasswordInitial()) {
    on<ChangePasswordSubmitted>(_onSubmitted);
  }

  Future<void> _onSubmitted(
    ChangePasswordSubmitted event,
    Emitter<ChangePasswordState> emit,
  ) async {
    emit(ChangePasswordLoading());
    try {
      await changePasswordUseCase(
        event.role,
        event.id,
        event.currentPassword,
        event.newPassword,
      );
      emit(ChangePasswordSuccess());
    } on Failure catch (f) {
      emit(ChangePasswordFailure(f.message));
    } catch (_) {
      emit(const ChangePasswordFailure('Ocurrió un error inesperado'));
    }
  }
}
