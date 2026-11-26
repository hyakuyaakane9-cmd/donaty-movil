import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donation_admin/domain/usecases/donation_admin_usecases.dart';

// ---------- Eventos ----------
abstract class AdminDonationsEvent extends Equatable {
  const AdminDonationsEvent();
  @override
  List<Object?> get props => [];
}

class AdminDonationsRequested extends AdminDonationsEvent {
  /// En true no muestra el cargando (se usa al jalar para actualizar).
  final bool silent;
  final Completer<void>? completer;

  const AdminDonationsRequested({this.silent = false, this.completer});

  @override
  List<Object?> get props => [silent];
}

class AdminDonationAssignRequested extends AdminDonationsEvent {
  final AdminDonation donation;
  final AssignableCollector collector;

  const AdminDonationAssignRequested({
    required this.donation,
    required this.collector,
  });

  @override
  List<Object?> get props => [donation.id, collector.id];
}

// ---------- Estados ----------
abstract class AdminDonationsState extends Equatable {
  const AdminDonationsState();
  @override
  List<Object?> get props => [];
}

class AdminDonationsInitial extends AdminDonationsState {}

class AdminDonationsLoading extends AdminDonationsState {}

class AdminDonationsFailure extends AdminDonationsState {
  final String message;
  const AdminDonationsFailure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Lista cargada. Los demás estados que muestran la lista extienden este.
class AdminDonationsLoaded extends AdminDonationsState {
  final List<AdminDonation> items;
  const AdminDonationsLoaded(this.items);

  @override
  List<Object?> get props => [items];
}

class AdminDonationsBusy extends AdminDonationsLoaded {
  final String busyId;
  const AdminDonationsBusy(super.items, this.busyId);

  @override
  List<Object?> get props => [items, busyId];
}

class AdminAssignSuccess extends AdminDonationsLoaded {
  final String message;
  final int stamp;

  AdminAssignSuccess(super.items, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [items, message, stamp];
}

class AdminAssignFailure extends AdminDonationsLoaded {
  final String message;
  final int stamp;

  AdminAssignFailure(super.items, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [items, message, stamp];
}

/// Falló al actualizar la lista, pero se conserva la que ya se veía.
class AdminDonationsRefreshFailure extends AdminDonationsLoaded {
  final String message;
  final int stamp;

  AdminDonationsRefreshFailure(super.items, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [items, message, stamp];
}

// ---------- Bloc ----------
class AdminDonationsBloc
    extends Bloc<AdminDonationsEvent, AdminDonationsState> {
  final GetAdminDonationsUseCase getDonationsUseCase;
  final AssignDonationUseCase assignUseCase;

  AdminDonationsBloc({
    required this.getDonationsUseCase,
    required this.assignUseCase,
  }) : super(AdminDonationsInitial()) {
    on<AdminDonationsRequested>(_onRequested);
    on<AdminDonationAssignRequested>(_onAssign);
  }

  Future<void> _onRequested(
    AdminDonationsRequested event,
    Emitter<AdminDonationsState> emit,
  ) async {
    final current = state;
    final previous = current is AdminDonationsLoaded ? current.items : null;

    if (!event.silent) emit(AdminDonationsLoading());
    try {
      final items = await getDonationsUseCase();
      emit(AdminDonationsLoaded(items));
    } on Failure catch (f) {
      emit(_loadFailure(previous, f.message));
    } catch (_) {
      emit(_loadFailure(previous, 'Ocurrió un error inesperado'));
    } finally {
      event.completer?.complete();
    }
  }

  AdminDonationsState _loadFailure(
    List<AdminDonation>? previous,
    String message,
  ) {
    if (previous != null)
      return AdminDonationsRefreshFailure(previous, message);
    return AdminDonationsFailure(message);
  }

  Future<void> _onAssign(
    AdminDonationAssignRequested event,
    Emitter<AdminDonationsState> emit,
  ) async {
    final current = state;
    if (current is! AdminDonationsLoaded || current is AdminDonationsBusy) {
      return;
    }
    final previous = current.items;

    emit(AdminDonationsBusy(previous, event.donation.id));
    try {
      final result = await assignUseCase(
        donationId: event.donation.id,
        collectorId: event.collector.id,
      );

      // Se vuelve a cargar la lista para ver el estado y el recolector reales.
      var items = previous;
      try {
        items = await getDonationsUseCase();
      } catch (_) {
        // Si falla la recarga se conserva lo que ya se veía.
      }
      emit(AdminAssignSuccess(items, result.message));
    } on Failure catch (f) {
      emit(AdminAssignFailure(previous, f.message));
    } catch (_) {
      emit(AdminAssignFailure(previous, 'Ocurrió un error inesperado'));
    }
  }
}
