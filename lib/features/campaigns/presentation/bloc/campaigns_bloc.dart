import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_history_entry.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';

// ---------- Eventos ----------
abstract class CampaignsEvent extends Equatable {
  const CampaignsEvent();
  @override
  List<Object?> get props => [];
}

class CampaignsRequested extends CampaignsEvent {
  /// En true no muestra el cargando (se usa al jalar para actualizar).
  final bool silent;
  final Completer<void>? completer;
  final String query;
  final String periodoAcademico;
  final bool includeCollectorHistory;
  final bool includeDonorHistory;

  const CampaignsRequested({
    this.silent = false,
    this.completer,
    this.query = '',
    this.periodoAcademico = '',
    this.includeCollectorHistory = false,
    this.includeDonorHistory = false,
  });

  @override
  List<Object?> get props => [
    silent,
    query,
    periodoAcademico,
    includeCollectorHistory,
    includeDonorHistory,
  ];
}

// ---------- Estados ----------
abstract class CampaignsState extends Equatable {
  const CampaignsState();
  @override
  List<Object?> get props => [];
}

class CampaignsInitial extends CampaignsState {}

class CampaignsLoading extends CampaignsState {}

class CampaignsFailure extends CampaignsState {
  final String message;
  const CampaignsFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class CampaignsLoaded extends CampaignsState {
  final List<Campaign> campaigns;
  const CampaignsLoaded(this.campaigns);

  @override
  List<Object?> get props => [campaigns];
}

class CampaignsHistoryFailure extends CampaignsLoaded {
  final String message;

  const CampaignsHistoryFailure(super.campaigns, this.message);

  @override
  List<Object?> get props => [campaigns, message];
}

/// Falló al actualizar, pero se conserva la lista que ya se veía.
class CampaignsRefreshFailure extends CampaignsLoaded {
  final String message;
  final int stamp;

  CampaignsRefreshFailure(super.campaigns, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [campaigns, message, stamp];
}

// ---------- Bloc ----------
class CampaignsBloc extends Bloc<CampaignsEvent, CampaignsState> {
  final GetCampaignsUseCase getCampaignsUseCase;
  final GetCampaignHistoryUseCase? getCampaignHistoryUseCase;

  CampaignsBloc(this.getCampaignsUseCase, {this.getCampaignHistoryUseCase})
    : super(CampaignsInitial()) {
    on<CampaignsRequested>(_onRequested);
  }

  Future<void> _onRequested(
    CampaignsRequested event,
    Emitter<CampaignsState> emit,
  ) async {
    final current = state;
    final previous = current is CampaignsLoaded ? current.campaigns : null;

    if (!event.silent) emit(CampaignsLoading());
    try {
      final campaigns = await getCampaignsUseCase(
        query: event.query,
        periodoAcademico: event.periodoAcademico,
      );
      final allCampaigns = <Campaign>[...campaigns];
      String? donorHistoryFailure;
      if (event.includeCollectorHistory || event.includeDonorHistory) {
        final historyUseCase = getCampaignHistoryUseCase;
        if (historyUseCase == null) {
          if (event.includeCollectorHistory) {
            throw const Failure(
              'No está disponible la consulta del historial de campañas.',
            );
          }
          donorHistoryFailure =
              'No está disponible la consulta de campañas finalizadas.';
        } else {
          try {
            final history = await historyUseCase(
              query: event.query,
              periodoAcademico: event.periodoAcademico,
            );
            final knownIds = allCampaigns
                .map((campaign) => campaign.id)
                .toSet();
            allCampaigns.addAll(
              history
                  .where(
                    (entry) =>
                        entry.id.isNotEmpty && !knownIds.contains(entry.id),
                  )
                  .map(_campaignFromHistory),
            );
          } on Failure catch (failure) {
            if (event.includeCollectorHistory) rethrow;
            donorHistoryFailure = failure.message;
          } catch (error) {
            if (event.includeCollectorHistory) rethrow;
            donorHistoryFailure =
                'No se pudieron cargar las campañas finalizadas.';
            // Preserve the available campaign list while surfacing the failure.
            addError(error, StackTrace.current);
          }
        }
      }
      final sortedCampaigns = _sorted(allCampaigns);
      if (donorHistoryFailure != null) {
        emit(CampaignsHistoryFailure(sortedCampaigns, donorHistoryFailure));
      } else {
        emit(CampaignsLoaded(sortedCampaigns));
      }
    } on Failure catch (f) {
      emit(_failure(previous, f.message));
    } catch (_) {
      emit(_failure(previous, 'Ocurrió un error inesperado'));
    } finally {
      event.completer?.complete();
    }
  }

  Campaign _campaignFromHistory(CampaignHistoryEntry entry) => Campaign(
    id: entry.id,
    titulo: entry.name,
    descripcion: '',
    imagenUrl: entry.imageUrl,
    fechaInicio: entry.startsAt,
    fechaFin: entry.endsAt,
    periodoAcademico: entry.periodoAcademico,
    createdAt: entry.registeredAt,
    estadoTexto: entry.status,
    activaFlag: entry.status.toLowerCase() == 'activa',
    donacionesAsignadas: entry.totalDonations,
  );

  CampaignsState _failure(List<Campaign>? previous, String message) {
    if (previous != null) return CampaignsRefreshFailure(previous, message);
    return CampaignsFailure(message);
  }

  /// Activas primero (las que terminan antes arriba), luego próximas y al final
  /// las finalizadas (las más recientes primero).
  List<Campaign> _sorted(List<Campaign> items) {
    const order = {
      CampaignStatus.active: 0,
      CampaignStatus.upcoming: 1,
      CampaignStatus.finished: 2,
    };
    final list = [...items];
    list.sort((a, b) {
      final byStatus = order[a.status]!.compareTo(order[b.status]!);
      if (byStatus != 0) return byStatus;
      final aEnd = a.fechaFin ?? DateTime(9999);
      final bEnd = b.fechaFin ?? DateTime(9999);
      return a.status == CampaignStatus.finished
          ? bEnd.compareTo(aEnd)
          : aEnd.compareTo(bEnd);
    });
    return list;
  }
}
