import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/domain/usecases/campaign_admin_usecases.dart';

abstract class CampaignAdminEvent extends Equatable {
  const CampaignAdminEvent();

  @override
  List<Object?> get props => [];
}

class CampaignAdminRequested extends CampaignAdminEvent {
  final bool silent;
  final Completer<void>? completer;

  const CampaignAdminRequested({this.silent = false, this.completer});

  @override
  List<Object?> get props => [silent];
}

class CampaignSaveRequested extends CampaignAdminEvent {
  final String? id;
  final CampaignInput input;

  const CampaignSaveRequested({this.id, required this.input});

  @override
  List<Object?> get props => [id, input.nombre, input.descripcion];
}

class CampaignActiveChangeRequested extends CampaignAdminEvent {
  final AdminCampaign campaign;
  final bool active;

  const CampaignActiveChangeRequested({
    required this.campaign,
    required this.active,
  });

  @override
  List<Object?> get props => [campaign, active];
}

class CampaignStatusChangeRequested extends CampaignAdminEvent {
  final AdminCampaign campaign;
  final String status;

  const CampaignStatusChangeRequested({
    required this.campaign,
    required this.status,
  });

  @override
  List<Object?> get props => [campaign, status];
}

class CampaignDeleteRequested extends CampaignAdminEvent {
  final AdminCampaign campaign;

  const CampaignDeleteRequested(this.campaign);

  @override
  List<Object?> get props => [campaign];
}

abstract class CampaignAdminState extends Equatable {
  const CampaignAdminState();

  @override
  List<Object?> get props => [];
}

class CampaignAdminInitial extends CampaignAdminState {}

class CampaignAdminLoading extends CampaignAdminState {}

class CampaignAdminFailure extends CampaignAdminState {
  final String message;

  const CampaignAdminFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class CampaignAdminLoaded extends CampaignAdminState {
  final List<AdminCampaign> campaigns;

  const CampaignAdminLoaded(this.campaigns);

  @override
  List<Object?> get props => [campaigns];
}

class CampaignAdminBusy extends CampaignAdminLoaded {
  final String busyId;

  const CampaignAdminBusy(super.campaigns, this.busyId);

  @override
  List<Object?> get props => [campaigns, busyId];
}

class CampaignAdminActionSuccess extends CampaignAdminLoaded {
  final String message;
  final String? savedId;
  final String? deletedId;
  final int stamp;

  CampaignAdminActionSuccess(
    super.campaigns,
    this.message, {
    this.savedId,
    this.deletedId,
  }) : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [campaigns, message, savedId, deletedId, stamp];
}

class CampaignAdminActionFailure extends CampaignAdminLoaded {
  final String message;
  final int stamp;

  CampaignAdminActionFailure(super.campaigns, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [campaigns, message, stamp];
}

class CampaignAdminRefreshFailure extends CampaignAdminLoaded {
  final String message;
  final int stamp;

  CampaignAdminRefreshFailure(super.campaigns, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [campaigns, message, stamp];
}

class CampaignAdminBloc extends Bloc<CampaignAdminEvent, CampaignAdminState> {
  final GetAdminCampaignsUseCase getCampaignsUseCase;
  final SaveCampaignUseCase saveCampaignUseCase;
  final SetCampaignActiveUseCase setActiveUseCase;
  final SetCampaignStatusUseCase setStatusUseCase;
  final DeleteCampaignUseCase deleteCampaignUseCase;

  CampaignAdminBloc({
    required this.getCampaignsUseCase,
    required this.saveCampaignUseCase,
    required this.setActiveUseCase,
    required this.setStatusUseCase,
    required this.deleteCampaignUseCase,
  }) : super(CampaignAdminInitial()) {
    on<CampaignAdminRequested>(_onRequested);
    on<CampaignSaveRequested>(_onSave);
    on<CampaignActiveChangeRequested>(_onActiveChange);
    on<CampaignStatusChangeRequested>(_onStatusChange);
    on<CampaignDeleteRequested>(_onDelete);
  }

  bool _isCampaignClosed(List<AdminCampaign> campaigns, String id) =>
      campaigns.any((campaign) => campaign.id == id && campaign.isClosed);

  String _closedCampaignMessage(String campaignName) =>
      'La campaña "$campaignName" ya finalizó y no admite modificaciones.';

  Future<void> _onRequested(
    CampaignAdminRequested event,
    Emitter<CampaignAdminState> emit,
  ) async {
    final current = state;
    final previous = current is CampaignAdminLoaded ? current.campaigns : null;
    if (!event.silent) emit(CampaignAdminLoading());
    try {
      emit(CampaignAdminLoaded(await getCampaignsUseCase()));
    } on Failure catch (failure) {
      emit(_loadFailure(previous, failure.message));
    } catch (_) {
      emit(_loadFailure(previous, 'Ocurrió un error inesperado'));
    } finally {
      final completer = event.completer;
      if (completer != null && !completer.isCompleted) completer.complete();
    }
  }

  CampaignAdminState _loadFailure(
    List<AdminCampaign>? previous,
    String message,
  ) => previous == null
      ? CampaignAdminFailure(message)
      : CampaignAdminRefreshFailure(previous, message);

  Future<void> _onSave(
    CampaignSaveRequested event,
    Emitter<CampaignAdminState> emit,
  ) async {
    final current = state;
    if (current is! CampaignAdminLoaded || current is CampaignAdminBusy) return;
    final previous = current.campaigns;
    final campaignId = event.id;
    if (campaignId != null && _isCampaignClosed(previous, campaignId)) {
      final campaign = previous.firstWhere((item) => item.id == campaignId);
      emit(
        CampaignAdminActionFailure(
          previous,
          _closedCampaignMessage(campaign.nombre),
        ),
      );
      return;
    }
    emit(CampaignAdminBusy(previous, event.id ?? 'new'));
    try {
      final result = await saveCampaignUseCase(event.id, event.input);
      final updated = event.id == null
          ? [result.campaign, ...previous]
          : _replace(previous, result.campaign);
      emit(
        CampaignAdminActionSuccess(
          updated,
          result.message,
          savedId: result.campaign.id,
        ),
      );
    } on Failure catch (failure) {
      emit(CampaignAdminActionFailure(previous, failure.message));
    } catch (_) {
      emit(CampaignAdminActionFailure(previous, 'Ocurrió un error inesperado'));
    }
  }

  Future<void> _onActiveChange(
    CampaignActiveChangeRequested event,
    Emitter<CampaignAdminState> emit,
  ) async {
    final current = state;
    if (current is! CampaignAdminLoaded || current is CampaignAdminBusy) return;
    final previous = current.campaigns;
    if (event.campaign.isClosed ||
        _isCampaignClosed(previous, event.campaign.id)) {
      emit(
        CampaignAdminActionFailure(
          previous,
          _closedCampaignMessage(event.campaign.nombre),
        ),
      );
      return;
    }
    emit(CampaignAdminBusy(previous, event.campaign.id));
    try {
      final result = await setActiveUseCase(event.campaign.id, event.active);
      emit(
        CampaignAdminActionSuccess(
          _replace(previous, result.campaign),
          result.message,
          savedId: result.campaign.id,
        ),
      );
    } on Failure catch (failure) {
      emit(CampaignAdminActionFailure(previous, failure.message));
    } catch (_) {
      emit(CampaignAdminActionFailure(previous, 'Ocurrió un error inesperado'));
    }
  }

  Future<void> _onStatusChange(
    CampaignStatusChangeRequested event,
    Emitter<CampaignAdminState> emit,
  ) async {
    final current = state;
    if (current is! CampaignAdminLoaded || current is CampaignAdminBusy) return;
    final previous = current.campaigns;
    if (event.campaign.isClosed ||
        _isCampaignClosed(previous, event.campaign.id)) {
      emit(
        CampaignAdminActionFailure(
          previous,
          _closedCampaignMessage(event.campaign.nombre),
        ),
      );
      return;
    }
    emit(CampaignAdminBusy(previous, event.campaign.id));
    try {
      final result = await setStatusUseCase(event.campaign.id, event.status);
      emit(
        CampaignAdminActionSuccess(
          _replace(previous, result.campaign),
          result.message,
          savedId: result.campaign.id,
        ),
      );
    } on Failure catch (failure) {
      emit(CampaignAdminActionFailure(previous, failure.message));
    } catch (_) {
      emit(CampaignAdminActionFailure(previous, 'Ocurrió un error inesperado'));
    }
  }

  Future<void> _onDelete(
    CampaignDeleteRequested event,
    Emitter<CampaignAdminState> emit,
  ) async {
    final current = state;
    if (current is! CampaignAdminLoaded || current is CampaignAdminBusy) return;
    final previous = current.campaigns;
    if (event.campaign.isClosed ||
        _isCampaignClosed(previous, event.campaign.id)) {
      emit(
        CampaignAdminActionFailure(
          previous,
          _closedCampaignMessage(event.campaign.nombre),
        ),
      );
      return;
    }
    emit(CampaignAdminBusy(previous, event.campaign.id));
    try {
      final result = await deleteCampaignUseCase(event.campaign.id);
      emit(
        CampaignAdminActionSuccess(
          previous.where((item) => item.id != result.id).toList(),
          result.message,
          deletedId: result.id,
        ),
      );
    } on Failure catch (failure) {
      emit(CampaignAdminActionFailure(previous, failure.message));
    } catch (_) {
      emit(CampaignAdminActionFailure(previous, 'Ocurrió un error inesperado'));
    }
  }

  List<AdminCampaign> _replace(
    List<AdminCampaign> campaigns,
    AdminCampaign updated,
  ) => campaigns
      .map(
        (campaign) => campaign.id == updated.id
            ? updated.copyWith(totalDonaciones: campaign.totalDonaciones)
            : campaign,
      )
      .toList();
}
