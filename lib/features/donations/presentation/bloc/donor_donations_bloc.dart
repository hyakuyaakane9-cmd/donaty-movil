import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';

// ---------- Eventos ----------

abstract class DonorDonationsEvent extends Equatable {
  const DonorDonationsEvent();

  @override
  List<Object?> get props => [];
}

class DonorDonationsRequested extends DonorDonationsEvent {
  /// En true no muestra el cargando; se usa al actualizar con gesto.
  final bool silent;
  final Completer<void>? completer;

  const DonorDonationsRequested({this.silent = false, this.completer});

  @override
  List<Object?> get props => [silent];
}

class DonationSaveRequested extends DonorDonationsEvent {
  /// null = registrar una donación nueva.
  final String? id;
  final DonationInput input;

  const DonationSaveRequested({this.id, required this.input});

  @override
  List<Object?> get props => [
    id,
    input.campanaId,
    input.categoriaId,
    input.categoria,
    input.subcategoria,
    input.subcategoriaId,
    input.descripcion,
    input.cantidad,
    input.direccionEntrega,
    input.telefonoContacto,
  ];
}

class DonationDeleteRequested extends DonorDonationsEvent {
  final Donation donation;

  const DonationDeleteRequested(this.donation);

  @override
  List<Object?> get props => [donation];
}

// ---------- Estados ----------

abstract class DonorDonationsState extends Equatable {
  const DonorDonationsState();

  @override
  List<Object?> get props => [];
}

class DonorDonationsInitial extends DonorDonationsState {}

class DonorDonationsLoading extends DonorDonationsState {}

class DonorDonationsFailure extends DonorDonationsState {
  final String message;

  const DonorDonationsFailure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Lista cargada. Los estados de operación también conservan la lista.
class DonorDonationsLoaded extends DonorDonationsState {
  final List<Donation> items;

  const DonorDonationsLoaded(this.items);

  @override
  List<Object?> get props => [items];
}

/// Operación en curso. "new" identifica un registro nuevo.
class DonorDonationsBusy extends DonorDonationsLoaded {
  final String busyId;

  const DonorDonationsBusy(super.items, this.busyId);

  @override
  List<Object?> get props => [items, busyId];
}

enum DonorActionKind { saved, deleted }

class DonorActionSuccess extends DonorDonationsLoaded {
  final String message;
  final DonorActionKind kind;
  final int stamp;

  DonorActionSuccess(super.items, this.message, this.kind)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [items, message, kind, stamp];
}

class DonorActionFailure extends DonorDonationsLoaded {
  final String message;
  final int stamp;

  DonorActionFailure(super.items, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [items, message, stamp];
}

/// Falló la actualización de la lista, pero conserva los datos anteriores.
class DonorDonationsRefreshFailure extends DonorDonationsLoaded {
  final String message;
  final int stamp;

  DonorDonationsRefreshFailure(super.items, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [items, message, stamp];
}

// ---------- BLoC ----------

class DonorDonationsBloc
    extends Bloc<DonorDonationsEvent, DonorDonationsState> {
  final GetMyDonationsUseCase getMyUseCase;
  final SaveDonationUseCase saveUseCase;
  final DeleteDonationUseCase deleteUseCase;

  DonorDonationsBloc({
    required this.getMyUseCase,
    required this.saveUseCase,
    required this.deleteUseCase,
  }) : super(DonorDonationsInitial()) {
    on<DonorDonationsRequested>(_onRequested);
    on<DonationSaveRequested>(_onSave);
    on<DonationDeleteRequested>(_onDelete);
  }

  Future<void> _onRequested(
    DonorDonationsRequested event,
    Emitter<DonorDonationsState> emit,
  ) async {
    final current = state;
    final previous = current is DonorDonationsLoaded ? current.items : null;

    if (!event.silent) {
      emit(DonorDonationsLoading());
    }

    try {
      final items = await getMyUseCase();
      emit(DonorDonationsLoaded(items));
    } on Failure catch (failure) {
      emit(_loadFailure(previous, failure.message));
    } catch (_) {
      emit(_loadFailure(previous, 'Ocurrió un error inesperado'));
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
  }

  DonorDonationsState _loadFailure(List<Donation>? previous, String message) {
    if (previous != null) {
      return DonorDonationsRefreshFailure(previous, message);
    }

    return DonorDonationsFailure(message);
  }

  Future<void> _onSave(
    DonationSaveRequested event,
    Emitter<DonorDonationsState> emit,
  ) async {
    final current = state;

    if (current is! DonorDonationsLoaded || current is DonorDonationsBusy) {
      return;
    }

    final previous = current.items;

    emit(DonorDonationsBusy(previous, event.id ?? 'new'));

    try {
      final result = await saveUseCase(event.id, event.input);

      List<Donation> items;
      try {
        items = await getMyUseCase();
      } on Failure catch (failure) {
        emit(
          DonorDonationsRefreshFailure(
            _includeReturnedDonation(previous, result.donation),
            'La donación se guardó, pero no se pudo actualizar la lista: '
            '${failure.message}',
          ),
        );
        return;
      } catch (_) {
        emit(
          DonorDonationsRefreshFailure(
            _includeReturnedDonation(previous, result.donation),
            'La donación se guardó, pero no se pudo actualizar la lista.',
          ),
        );
        return;
      }

      items = _includeReturnedDonation(items, result.donation);

      emit(DonorActionSuccess(items, result.message, DonorActionKind.saved));
    } on Failure catch (failure) {
      emit(DonorActionFailure(previous, failure.message));
    } catch (_) {
      emit(DonorActionFailure(previous, 'Ocurrió un error inesperado'));
    }
  }

  List<Donation> _includeReturnedDonation(
    List<Donation> items,
    Donation? returnedDonation,
  ) {
    if (returnedDonation == null || returnedDonation.id.isEmpty) return items;

    final merged = [...items];
    final index = merged.indexWhere(
      (donation) => donation.id == returnedDonation.id,
    );
    if (index < 0) {
      merged.insert(0, returnedDonation);
    } else {
      merged[index] = returnedDonation;
    }
    return merged;
  }

  Future<void> _onDelete(
    DonationDeleteRequested event,
    Emitter<DonorDonationsState> emit,
  ) async {
    final current = state;

    if (current is! DonorDonationsLoaded || current is DonorDonationsBusy) {
      return;
    }

    final previous = current.items;

    emit(DonorDonationsBusy(previous, event.donation.id));

    try {
      final result = await deleteUseCase(event.donation.id);

      List<Donation> items;
      try {
        items = await getMyUseCase();
      } on Failure catch (failure) {
        final fallback = previous
            .where((donation) => donation.id != event.donation.id)
            .toList();

        emit(
          DonorDonationsRefreshFailure(
            fallback,
            'La donación se eliminó, pero no se pudo actualizar la lista: '
            '${failure.message}',
          ),
        );
        return;
      } catch (_) {
        final fallback = previous
            .where((donation) => donation.id != event.donation.id)
            .toList();

        emit(
          DonorDonationsRefreshFailure(
            fallback,
            'La donación se eliminó, pero no se pudo actualizar la lista.',
          ),
        );
        return;
      }

      emit(DonorActionSuccess(items, result.message, DonorActionKind.deleted));
    } on Failure catch (failure) {
      emit(DonorActionFailure(previous, failure.message));
    } catch (_) {
      emit(DonorActionFailure(previous, 'Ocurrió un error inesperado'));
    }
  }
}
