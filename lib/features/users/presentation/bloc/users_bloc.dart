import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';
import 'package:donaty_movil/features/users/domain/usecases/user_admin_usecases.dart';

// ---------- Eventos ----------
abstract class UsersEvent extends Equatable {
  const UsersEvent();
  @override
  List<Object?> get props => [];
}

class UsersRequested extends UsersEvent {
  /// En true no muestra el cargando (se usa al jalar para actualizar).
  final bool silent;
  final Completer<void>? completer;

  const UsersRequested({this.silent = false, this.completer});

  @override
  List<Object?> get props => [silent];
}

class UserActiveChangeRequested extends UsersEvent {
  final ManagedUser user;
  final bool active;

  const UserActiveChangeRequested({required this.user, required this.active});

  @override
  List<Object?> get props => [user, active];
}

class UserProfileUpdateRequested extends UsersEvent {
  final ManagedUser user;
  final String nombre;
  final String apellido;
  final String email;
  final String telefono;
  final String direccion;
  final String role;

  const UserProfileUpdateRequested({
    required this.user,
    required this.nombre,
    required this.apellido,
    required this.email,
    required this.telefono,
    required this.direccion,
    required this.role,
  });

  @override
  List<Object?> get props => [
    user,
    nombre,
    apellido,
    email,
    telefono,
    direccion,
    role,
  ];
}

class CollectorDecisionRequested extends UsersEvent {
  final ManagedUser user;
  final bool approve;

  const CollectorDecisionRequested({required this.user, required this.approve});

  @override
  List<Object?> get props => [user, approve];
}

// ---------- Estados ----------
abstract class UsersState extends Equatable {
  const UsersState();
  @override
  List<Object?> get props => [];
}

class UsersInitial extends UsersState {}

class UsersLoading extends UsersState {}

class UsersFailure extends UsersState {
  final String message;
  const UsersFailure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Lista cargada. Los demás estados que muestran la lista extienden este.
class UsersLoaded extends UsersState {
  final List<ManagedUser> users;
  const UsersLoaded(this.users);

  @override
  List<Object?> get props => [users];
}

class UsersBusy extends UsersLoaded {
  final String busyId;
  const UsersBusy(super.users, this.busyId);

  @override
  List<Object?> get props => [users, busyId];
}

class UsersActionSuccess extends UsersLoaded {
  final String message;
  final int stamp;

  UsersActionSuccess(super.users, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [users, message, stamp];
}

class UsersActionFailure extends UsersLoaded {
  final String message;
  final int stamp;

  UsersActionFailure(super.users, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [users, message, stamp];
}

/// Falló al actualizar la lista, pero se conserva la que ya se veía.
class UsersRefreshFailure extends UsersLoaded {
  final String message;
  final int stamp;

  UsersRefreshFailure(super.users, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [users, message, stamp];
}

// ---------- Bloc ----------
class UsersBloc extends Bloc<UsersEvent, UsersState> {
  final GetManagedUsersUseCase getUsersUseCase;
  final SetUserActiveUseCase setActiveUseCase;
  final DecideCollectorUseCase decideCollectorUseCase;
  final UpdateManagedUserUseCase updateUserUseCase;

  UsersBloc({
    required this.getUsersUseCase,
    required this.setActiveUseCase,
    required this.decideCollectorUseCase,
    required this.updateUserUseCase,
  }) : super(UsersInitial()) {
    on<UsersRequested>(_onRequested);
    on<UserActiveChangeRequested>(_onActiveChange);
    on<UserProfileUpdateRequested>(_onProfileUpdate);
    on<CollectorDecisionRequested>(_onDecision);
  }

  Future<void> _onRequested(
    UsersRequested event,
    Emitter<UsersState> emit,
  ) async {
    final current = state;
    final previous = current is UsersLoaded ? current.users : null;

    if (!event.silent) emit(UsersLoading());
    try {
      final users = await getUsersUseCase();
      emit(UsersLoaded(users));
    } on Failure catch (f) {
      emit(_failure(previous, f.message));
    } catch (_) {
      emit(_failure(previous, 'Ocurrió un error inesperado'));
    } finally {
      event.completer?.complete();
    }
  }

  UsersState _failure(List<ManagedUser>? previous, String message) {
    if (previous != null) return UsersRefreshFailure(previous, message);
    return UsersFailure(message);
  }

  Future<void> _onActiveChange(
    UserActiveChangeRequested event,
    Emitter<UsersState> emit,
  ) {
    return _runAction(
      emit,
      event.user.id,
      () => setActiveUseCase(
        role: event.user.role,
        id: event.user.id,
        active: event.active,
      ),
    );
  }

  Future<void> _onDecision(
    CollectorDecisionRequested event,
    Emitter<UsersState> emit,
  ) {
    return _runAction(
      emit,
      event.user.id,
      () => decideCollectorUseCase(id: event.user.id, approve: event.approve),
    );
  }

  Future<void> _onProfileUpdate(
    UserProfileUpdateRequested event,
    Emitter<UsersState> emit,
  ) {
    return _runAction(
      emit,
      event.user.id,
      () => updateUserUseCase(
        user: event.user,
        nombre: event.nombre,
        apellido: event.apellido,
        email: event.email,
        telefono: event.telefono,
        direccion: event.direccion,
        role: event.role,
      ),
    );
  }

  Future<void> _runAction(
    Emitter<UsersState> emit,
    String userId,
    Future<UserActionResult> Function() action,
  ) async {
    final current = state;
    if (current is! UsersLoaded || current is UsersBusy) return;
    final previous = current.users;

    emit(UsersBusy(previous, userId));
    try {
      final result = await action();
      final updated = previous
          .map((u) => u.id == result.user.id ? result.user : u)
          .toList();
      emit(UsersActionSuccess(updated, result.message));
    } on Failure catch (f) {
      emit(UsersActionFailure(previous, f.message));
    } catch (_) {
      emit(UsersActionFailure(previous, 'Ocurrió un error inesperado'));
    }
  }
}
