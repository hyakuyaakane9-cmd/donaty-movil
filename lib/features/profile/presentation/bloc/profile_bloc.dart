import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/profile/domain/entities/profile.dart';
import 'package:donaty_movil/features/profile/domain/usecases/profile_usecases.dart';

// ---------- Eventos ----------
abstract class ProfileEvent extends Equatable {
  const ProfileEvent();
  @override
  List<Object?> get props => [];
}

class ProfileLoadRequested extends ProfileEvent {
  final String role;
  const ProfileLoadRequested({required this.role});

  @override
  List<Object?> get props => [role];
}

class ProfileUpdateRequested extends ProfileEvent {
  final String role;
  final String id;
  final Map<String, String> fields;
  const ProfileUpdateRequested({
    required this.role,
    required this.id,
    required this.fields,
  });

  @override
  List<Object?> get props => [role, id, fields];
}

// ---------- Estados ----------
abstract class ProfileState extends Equatable {
  const ProfileState();
  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileLoadFailure extends ProfileState {
  final String message;
  const ProfileLoadFailure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Perfil cargado. Los demás estados que muestran el formulario extienden este.
class ProfileLoaded extends ProfileState {
  final Profile profile;
  const ProfileLoaded(this.profile);

  @override
  List<Object?> get props => [profile];
}

class ProfileSaving extends ProfileLoaded {
  const ProfileSaving(super.profile);
}

class ProfileSaveSuccess extends ProfileLoaded {
  const ProfileSaveSuccess(super.profile);
}

class ProfileSaveFailure extends ProfileLoaded {
  final String message;
  const ProfileSaveFailure(super.profile, this.message);

  @override
  List<Object?> get props => [profile, message];
}

// ---------- Bloc ----------
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final GetProfileUseCase getProfileUseCase;
  final UpdateProfileUseCase updateProfileUseCase;

  ProfileBloc({
    required this.getProfileUseCase,
    required this.updateProfileUseCase,
  }) : super(ProfileInitial()) {
    on<ProfileLoadRequested>(_onLoad);
    on<ProfileUpdateRequested>(_onUpdate);
  }

  Future<void> _onLoad(
    ProfileLoadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());
    try {
      final profile = await getProfileUseCase(event.role);
      emit(
        ProfileLoaded(
          profile.rol.isEmpty ? profile.copyWith(rol: event.role) : profile,
        ),
      );
    } on Failure catch (f) {
      emit(ProfileLoadFailure(f.message));
    } catch (_) {
      emit(const ProfileLoadFailure('Ocurrió un error inesperado'));
    }
  }

  Future<void> _onUpdate(
    ProfileUpdateRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final current = state;
    if (current is! ProfileLoaded) return;
    final previous = current.profile;

    emit(ProfileSaving(previous));
    try {
      final updated = await updateProfileUseCase(
        event.role,
        event.id,
        event.fields,
      );
      // Si la respuesta no trae algún dato, conservamos el que ya teníamos.
      emit(
        ProfileSaveSuccess(
          updated.copyWith(
            id: updated.id.isEmpty ? previous.id : null,
            rol: updated.rol.isEmpty ? previous.rol : null,
            fotoUrl: updated.fotoUrl.isEmpty ? previous.fotoUrl : null,
          ),
        ),
      );
    } on Failure catch (f) {
      emit(ProfileSaveFailure(previous, f.message));
    } catch (_) {
      emit(ProfileSaveFailure(previous, 'Ocurrió un error inesperado'));
    }
  }
}
