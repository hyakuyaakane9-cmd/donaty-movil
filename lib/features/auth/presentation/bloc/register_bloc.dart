import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/auth/domain/usecases/register_usecase.dart';

// ---------- Eventos ----------
abstract class RegisterEvent extends Equatable {
  const RegisterEvent();
  @override
  List<Object?> get props => [];
}

class RegisterSubmitted extends RegisterEvent {
  final String nombre;
  final String apellido;
  final String direccion;
  final String telefono;
  final String email;
  final String password;
  final String? ciudad;
  final String? sector;
  final String? fechaNacimiento;
  final String? universidad;
  final String? carrera;
  final String? semestre;
  final bool? perteneceAsociacion;
  final String? asociacionEstudiantil;
  final String? cargoAsociacion;
  final bool aceptaTerminos;
  final bool aceptaPrivacidad;

  /// 'donante' o 'recolector'. Decide a qué endpoint se envía el registro.
  final String rol;

  const RegisterSubmitted({
    required this.nombre,
    required this.apellido,
    required this.direccion,
    required this.telefono,
    required this.email,
    required this.password,
    required this.rol,
    this.ciudad,
    this.sector,
    this.fechaNacimiento,
    this.universidad,
    this.carrera,
    this.semestre,
    this.perteneceAsociacion,
    this.asociacionEstudiantil,
    this.cargoAsociacion,
    this.aceptaTerminos = false,
    this.aceptaPrivacidad = false,
  });

  @override
  List<Object?> get props => [
    nombre,
    apellido,
    direccion,
    telefono,
    email,
    password,
    rol,
    ciudad,
    sector,
    fechaNacimiento,
    universidad,
    carrera,
    semestre,
    perteneceAsociacion,
    asociacionEstudiantil,
    cargoAsociacion,
    aceptaTerminos,
    aceptaPrivacidad,
  ];
}

class ResendConfirmationRequested extends RegisterEvent {
  final String email;
  final String role;

  const ResendConfirmationRequested({required this.email, required this.role});

  @override
  List<Object?> get props => [email, role];
}

// ---------- Estados ----------
abstract class RegisterState extends Equatable {
  const RegisterState();
  @override
  List<Object?> get props => [];
}

class RegisterInitial extends RegisterState {}

class RegisterLoading extends RegisterState {}

class RegisterSuccess extends RegisterState {}

class RegisterFailure extends RegisterState {
  final String message;
  const RegisterFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class RegisterConfirmationResent extends RegisterState {
  final String message;

  const RegisterConfirmationResent(this.message);

  @override
  List<Object?> get props => [message];
}

class RegisterConfirmationResending extends RegisterState {}

class RegisterConfirmationResendFailure extends RegisterState {
  final String message;

  const RegisterConfirmationResendFailure(this.message);

  @override
  List<Object?> get props => [message];
}

// ---------- Bloc ----------
class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  final RegisterUseCase registerUseCase;
  final ResendConfirmationUseCase resendConfirmationUseCase;

  RegisterBloc(this.registerUseCase, this.resendConfirmationUseCase)
    : super(RegisterInitial()) {
    on<RegisterSubmitted>(_onSubmitted);
    on<ResendConfirmationRequested>(_onResendConfirmation);
  }

  Future<void> _onResendConfirmation(
    ResendConfirmationRequested event,
    Emitter<RegisterState> emit,
  ) async {
    emit(RegisterConfirmationResending());
    try {
      final message = await resendConfirmationUseCase(
        email: event.email,
        role: event.role,
      );
      emit(RegisterConfirmationResent(message));
    } on Failure catch (failure) {
      emit(RegisterConfirmationResendFailure(failure.message));
    } catch (_) {
      emit(
        const RegisterConfirmationResendFailure(
          'No se pudo reenviar el correo de confirmación.',
        ),
      );
    }
  }

  Future<void> _onSubmitted(
    RegisterSubmitted event,
    Emitter<RegisterState> emit,
  ) async {
    emit(RegisterLoading());
    try {
      await registerUseCase(
        nombre: event.nombre,
        apellido: event.apellido,
        direccion: event.direccion,
        telefono: event.telefono,
        email: event.email,
        password: event.password,
        rol: event.rol,
        ciudad: event.ciudad,
        sector: event.sector,
        fechaNacimiento: event.fechaNacimiento,
        universidad: event.universidad,
        carrera: event.carrera,
        semestre: event.semestre,
        perteneceAsociacion: event.perteneceAsociacion,
        asociacionEstudiantil: event.asociacionEstudiantil,
        cargoAsociacion: event.cargoAsociacion,
        aceptaTerminos: event.aceptaTerminos,
        aceptaPrivacidad: event.aceptaPrivacidad,
      );
      emit(RegisterSuccess());
    } on Failure catch (f) {
      emit(RegisterFailure(f.message));
    } catch (_) {
      emit(const RegisterFailure('Ocurrió un error inesperado'));
    }
  }
}
