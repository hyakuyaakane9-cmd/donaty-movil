import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';

// ---------- Eventos ----------

abstract class CollectorDonationsEvent extends Equatable {
  const CollectorDonationsEvent();

  @override
  List<Object?> get props => [];
}

class CollectorDonationsRequested extends CollectorDonationsEvent {
  final bool silent;
  final Completer<void>? completer;

  const CollectorDonationsRequested({this.silent = false, this.completer});

  @override
  List<Object?> get props => [silent];
}

class CollectorActionRequested extends CollectorDonationsEvent {
  final Donation donation;
  final CollectorAction action;

  /// Motivo opcional al devolver una donación.
  final String reason;
  final List<ClassifiedProduct> classifiedProducts;
  final List<String> evidencePaths;
  final String idempotencyKey;
  final Map<String, String> deliveryDetails;

  const CollectorActionRequested({
    required this.donation,
    required this.action,
    this.reason = '',
    this.classifiedProducts = const [],
    this.evidencePaths = const [],
    this.idempotencyKey = '',
    this.deliveryDetails = const {},
  });

  @override
  List<Object?> get props => [
    donation,
    action,
    reason,
    classifiedProducts,
    evidencePaths,
    idempotencyKey,
    deliveryDetails,
  ];
}

// ---------- Estados ----------

abstract class CollectorDonationsState extends Equatable {
  const CollectorDonationsState();

  @override
  List<Object?> get props => [];
}

class CollectorDonationsInitial extends CollectorDonationsState {}

class CollectorDonationsLoading extends CollectorDonationsState {}

class CollectorDonationsFailure extends CollectorDonationsState {
  final String message;

  const CollectorDonationsFailure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Listas cargadas; los demás estados que muestran listas extienden este.
class CollectorDonationsLoaded extends CollectorDonationsState {
  final CollectorDonations data;

  const CollectorDonationsLoaded(this.data);

  @override
  List<Object?> get props => [data];
}

class CollectorDonationsBusy extends CollectorDonationsLoaded {
  final String busyId;

  const CollectorDonationsBusy(super.data, this.busyId);

  @override
  List<Object?> get props => [data, busyId];
}

class CollectorActionSuccess extends CollectorDonationsLoaded {
  final String message;
  final int stamp;

  CollectorActionSuccess(super.data, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [data, message, stamp];
}

class CollectorActionFailure extends CollectorDonationsLoaded {
  final String message;
  final int stamp;

  CollectorActionFailure(super.data, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [data, message, stamp];
}

/// La acción terminó, pero no se pudieron actualizar las listas.
class CollectorRefreshFailure extends CollectorDonationsLoaded {
  final String message;
  final int stamp;

  CollectorRefreshFailure(super.data, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [data, message, stamp];
}

// ---------- BLoC ----------

class CollectorDonationsBloc
    extends Bloc<CollectorDonationsEvent, CollectorDonationsState> {
  final GetCollectorDonationsUseCase getUseCase;
  final RunCollectorActionUseCase actionUseCase;
  int _requestVersion = 0;

  CollectorDonationsBloc({
    required this.getUseCase,
    required this.actionUseCase,
  }) : super(CollectorDonationsInitial()) {
    on<CollectorDonationsRequested>(_onRequested);
    on<CollectorActionRequested>(_onAction);
  }

  Future<void> _onRequested(
    CollectorDonationsRequested event,
    Emitter<CollectorDonationsState> emit,
  ) async {
    final requestVersion = ++_requestVersion;
    final current = state;
    final previous = current is CollectorDonationsLoaded ? current.data : null;

    if (!event.silent) {
      emit(CollectorDonationsLoading());
    }

    try {
      final data = await getUseCase();
      if (requestVersion == _requestVersion) {
        emit(CollectorDonationsLoaded(data));
      }
    } on Failure catch (failure) {
      if (requestVersion == _requestVersion) {
        emit(_loadFailure(previous, failure.message));
      }
    } catch (_) {
      if (requestVersion == _requestVersion) {
        emit(_loadFailure(previous, 'Ocurrió un error inesperado'));
      }
    } finally {
      final completer = event.completer;
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    }
  }

  CollectorDonationsState _loadFailure(
    CollectorDonations? previous,
    String message,
  ) {
    if (previous != null) {
      return CollectorRefreshFailure(previous, message);
    }

    return CollectorDonationsFailure(message);
  }

  Future<void> _onAction(
    CollectorActionRequested event,
    Emitter<CollectorDonationsState> emit,
  ) async {
    final current = state;

    if (current is! CollectorDonationsLoaded ||
        current is CollectorDonationsBusy) {
      return;
    }

    final previous = current.data;

    emit(CollectorDonationsBusy(previous, event.donation.id));

    try {
      final result = await actionUseCase(
        event.donation.id,
        event.action,
        reason: event.reason,
        classifiedProducts: event.classifiedProducts,
        evidencePaths: event.evidencePaths,
        idempotencyKey: event.idempotencyKey,
        deliveryDetails: event.deliveryDetails,
      );

      // La acción se completó. Ahora se actualizan las listas.
      try {
        final updatedData = await getUseCase();
        emit(CollectorActionSuccess(updatedData, result.message));
      } on Failure catch (failure) {
        emit(
          CollectorRefreshFailure(
            previous,
            'La acción se realizó, pero no se pudieron actualizar '
            'las listas: ${failure.message}',
          ),
        );
      } catch (_) {
        emit(
          CollectorRefreshFailure(
            previous,
            'La acción se realizó, pero no se pudieron actualizar '
            'las listas. Intenta actualizar nuevamente.',
          ),
        );
      }
    } on Failure catch (failure) {
      var failedData = previous;
      var message = failure.message;
      if (event.action == CollectorAction.classify) {
        try {
          failedData = await getUseCase();
        } on Failure catch (refreshFailure) {
          message =
              '$message. No se pudo actualizar la lista: '
              '${refreshFailure.message}';
        } catch (_) {
          message =
              '$message. No se pudo actualizar la lista; intenta actualizarla.';
        }
      }
      emit(CollectorActionFailure(failedData, message));
    } catch (_) {
      emit(CollectorActionFailure(previous, 'Ocurrió un error inesperado'));
    }
  }
}
